import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:ionicons/ionicons.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/dialog_utils.dart';
import 'services/notification_service.dart';
import 'core/services/user_stats_service.dart';
import 'core/utils/premium_header.dart';

// ---------------------------------------------------------------------------
// SETTINGS SCREEN
// ---------------------------------------------------------------------------

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color _dangerRed = Color(0xFFFF4B4B);

  late final DatabaseReference _dbRef;
  final User? _user = FirebaseAuth.instance.currentUser;
  final _secureStorage = const FlutterSecureStorage();

  String _displayName = 'User';
  String _email = '';
  int _avatarIndex = 0;
  bool _moodReminder = false;
  bool _breathingReminder = false;
  TimeOfDay _moodReminderTime = const TimeOfDay(hour: 20, minute: 0);
  TimeOfDay _breathingReminderTime = const TimeOfDay(hour: 8, minute: 0);

  @override
  void initState() {
    super.initState();
    _dbRef =
        FirebaseDatabase.instanceFor(
          app: Firebase.app(),
          databaseURL:
              const String.fromEnvironment('FIREBASE_DATABASE_URL'),
        ).ref();
    _loadUserData();
    _loadPrefs();
  }

  Future<void> _loadUserData() async {
    if (_user == null) return;
    _email = _user.email ?? '';
    if (_user.isAnonymous) {
      setState(() => _displayName = 'Guest User');
      return;
    }
    final snap = await _dbRef.child('users/${_user.uid}').get();
    if (snap.exists && mounted) {
      final data = snap.value as Map?;
      setState(() {
        _displayName =
            data?['username']?.toString() ??
            _user.displayName ??
            _user.email?.split('@')[0] ??
            'User';
        _avatarIndex = (data?['avatar'] as int?) ?? 0;
      });
    } else if (mounted) {
      setState(() {
        _displayName =
            _user.displayName ?? _user.email?.split('@')[0] ?? 'User';
      });
    }
  }

  Future<void> _loadPrefs() async {
    final strMoodReminder = await _secureStorage.read(
      key: 'notif_mood_reminder',
    );
    final strBreathingReminder = await _secureStorage.read(
      key: 'notif_breathing',
    );

    final strMoodHour = await _secureStorage.read(key: 'notif_mood_hour');
    final strMoodMin = await _secureStorage.read(key: 'notif_mood_min');

    final strBreathHour = await _secureStorage.read(key: 'notif_breath_hour');
    final strBreathMin = await _secureStorage.read(key: 'notif_breath_min');

    if (!mounted) return;
    setState(() {
      _moodReminder = strMoodReminder == 'true';
      _breathingReminder = strBreathingReminder == 'true';

      final moodHour = int.tryParse(strMoodHour ?? '') ?? 20;
      final moodMin = int.tryParse(strMoodMin ?? '') ?? 0;
      _moodReminderTime = TimeOfDay(hour: moodHour, minute: moodMin);

      final breathHour = int.tryParse(strBreathHour ?? '') ?? 8;
      final breathMin = int.tryParse(strBreathMin ?? '') ?? 0;
      _breathingReminderTime = TimeOfDay(hour: breathHour, minute: breathMin);
    });
  }

  Future<void> _saveToggle(String key, bool value) async {
    await _secureStorage.write(key: key, value: value.toString());
  }

  Future<void> _saveTime(String prefix, TimeOfDay time) async {
    await _secureStorage.write(
      key: '${prefix}_hour',
      value: time.hour.toString(),
    );
    await _secureStorage.write(
      key: '${prefix}_min',
      value: time.minute.toString(),
    );
  }

  void _scheduleMoodReminder() {
    if (_moodReminder) {
      NotificationService().scheduleDailyNotification(
        id: 1,
        title: 'Time for a Check-in',
        body: 'How are you feeling today? Take a moment to log your mood.',
        time: _moodReminderTime,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Mood reminder set for ${_moodReminderTime.format(context)}',
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else {
      NotificationService().cancelNotification(1);
    }
  }

  void _scheduleBreathingReminder() {
    if (_breathingReminder) {
      NotificationService().scheduleDailyNotification(
        id: 2,
        title: 'Take a Breath',
        body: 'Take a few minutes for a breathing exercise to center yourself.',
        time: _breathingReminderTime,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Breathing reminder set for ${_breathingReminderTime.format(context)}',
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else {
      NotificationService().cancelNotification(2);
    }
  }

  Future<void> _selectTime(BuildContext context, bool isMood) async {
    final initialTime = isMood ? _moodReminderTime : _breathingReminderTime;

    // We completely bypass showTimePicker because on older Android devices
    // (e.g. Galaxy J6+ running Android 8/9) the Material 3 time picker's
    // internal AnimatedContainer throws a BoxConstraints assertion error
    // when switching to keyboard input mode, ANR-crashing the whole app.
    // A custom Cupertino-style picker avoids ALL of that.
    final TimeOfDay? picked = await _showCustomTimePicker(context, initialTime);

    if (picked != null && picked != initialTime) {
      setState(() {
        if (isMood) {
          _moodReminderTime = picked;
          _saveTime('notif_mood', picked);
          _scheduleMoodReminder();
        } else {
          _breathingReminderTime = picked;
          _saveTime('notif_breath', picked);
          _scheduleBreathingReminder();
        }
      });
    }
  }

  /// Lightweight custom time picker that works reliably on all Android versions.
  Future<TimeOfDay?> _showCustomTimePicker(
    BuildContext context,
    TimeOfDay initial,
  ) async {
    int hour = initial.hour;
    int minute = initial.minute;
    bool isAm = hour < 12;
    int hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);

    return showDialog<TimeOfDay>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              title: const Text(
                'Select Time',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: Color(0xFF2D3142),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Hour / Minute / AM-PM spinners ──
                  Row(
                    children: [
                      // Hour
                      Expanded(
                        child: _TimeSpinner(
                          value: hour12,
                          min: 1,
                          max: 12,
                          label: 'HR',
                          onChanged:
                              (v) => setDlgState(() {
                                hour12 = v;
                                hour =
                                    isAm
                                        ? (v == 12 ? 0 : v)
                                        : (v == 12 ? 12 : v + 12);
                              }),
                        ),
                      ),
                      const Text(
                        ':',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      // Minute
                      Expanded(
                        child: _TimeSpinner(
                          value: minute,
                          min: 0,
                          max: 59,
                          label: 'MIN',
                          padZero: true,
                          onChanged: (v) => setDlgState(() => minute = v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // AM/PM toggle
                      Column(
                        children: [
                          _AmPmButton(
                            label: 'AM',
                            active: isAm,
                            onTap:
                                () => setDlgState(() {
                                  isAm = true;
                                  hour = hour12 == 12 ? 0 : hour12;
                                }),
                          ),
                          const SizedBox(height: 4),
                          _AmPmButton(
                            label: 'PM',
                            active: !isAm,
                            onTap:
                                () => setDlgState(() {
                                  isAm = false;
                                  hour = hour12 == 12 ? 12 : hour12 + 12;
                                }),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  onPressed:
                      () => Navigator.pop(
                        ctx,
                        TimeOfDay(hour: hour, minute: minute),
                      ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B8FD8),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── Avatar Data ──
  static const List<_AvatarOption> _avatars = [
    _AvatarOption(Ionicons.person, AppTheme.primaryBlue),
    _AvatarOption(Ionicons.happy, Color(0xFFF59E0B)),
    _AvatarOption(Ionicons.heart, Color(0xFFEF4444)),
    _AvatarOption(Ionicons.paw, Color(0xFF8B5CF6)),
    _AvatarOption(Ionicons.flower, Color(0xFFEC4899)),
    _AvatarOption(Ionicons.planet, Color(0xFF6366F1)),
    _AvatarOption(Ionicons.rocket, Color(0xFF14B8A6)),
    _AvatarOption(Ionicons.diamond, Color(0xFF0EA5E9)),
    _AvatarOption(Ionicons.leaf, Color(0xFF22C55E)),
    _AvatarOption(Ionicons.musical_notes, Color(0xFFA855F7)),
    _AvatarOption(Ionicons.star, Color(0xFFF97316)),
    _AvatarOption(Ionicons.flash, Color(0xFFEAB308)),
  ];

  // ── Actions ──

  void _showEditNameDialog() {
    final controller = TextEditingController(text: _displayName);
    DialogUtils.showCustomDialog(
      context: context,
      title: 'Edit Name',
      message: 'Enter your new display name.',
      confirmLabel: 'Save',
      icon: Ionicons.create_outline,
      iconColor: AppTheme.primaryBlue,
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        style: AppTheme.label16.copyWith(fontSize: 15),
        decoration: InputDecoration(
          hintText: 'Your name',
          filled: true,
          fillColor: const Color(0xFFF8F9FB),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[200]!),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppTheme.primaryBlue,
              width: 1.5,
            ),
          ),
        ),
      ),
    ).then((confirmed) async {
      if (confirmed == true) {
        final newName = controller.text.trim();
        if (newName.isEmpty) return;
        await _user?.updateDisplayName(newName);
        await _dbRef.child('users/${_user!.uid}/username').set(newName);
        if (mounted) setState(() => _displayName = newName);
      }
      controller.dispose();
    });
  }

  void _showAvatarPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  'Choose Avatar',
                  style: AppTheme.heading24.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 20),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                  ),
                  itemCount: _avatars.length,
                  itemBuilder: (context, index) {
                    final av = _avatars[index];
                    final selected = index == _avatarIndex;
                    return GestureDetector(
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        setState(() => _avatarIndex = index);
                        if (_user != null && !_user.isAnonymous) {
                          await _dbRef
                              .child('users/${_user.uid}/avatar')
                              .set(index);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: av.color.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border:
                              selected
                                  ? Border.all(color: av.color, width: 3)
                                  : null,
                        ),
                        child: Icon(av.icon, color: av.color, size: 28),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
    );
  }

  void _showLogoutDialog() {
    final isAnon = _user?.isAnonymous ?? false;
    final msg = isAnon 
        ? 'Guest data is lost on sign out. Create an account to save it. Exit anyway?' 
        : 'Are you sure you want to exit? Your session will be ended.';

    DialogUtils.showCustomDialog(
      context: context,
      title: 'Sign Out',
      message: msg,
      confirmLabel: 'Sign Out',
      confirmColor: _dangerRed,
      icon: Ionicons.log_out,
      iconColor: _dangerRed,
    ).then((confirmed) async {
      if (confirmed == true) {
        await FirebaseAuth.instance.signOut();
        UserStatsService.instance.clearAllState();
        await UserStatsService.instance.clearAllLocalData();
        if (mounted) {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil('/login', (route) => false);
        }
      }
    });
  }

  void _showDeleteAccountDialog() {
    if (_user == null || _user.isAnonymous) return;
    DialogUtils.showCustomDialog(
      context: context,
      title: 'Delete Account',
      message:
          'This will permanently delete your account and all associated data '
          '(mood logs, journal entries, assessments). This action cannot be undone.',
      confirmLabel: 'Delete Forever',
      confirmColor: _dangerRed,
      icon: Ionicons.trash,
      iconColor: _dangerRed,
    ).then((confirmed) async {
      if (confirmed == true) {
        try {
          // Delete user data from RTDB
          await _dbRef.child('users/${_user.uid}').remove();
          // Delete Firebase Auth account
          await _user.delete();
          if (mounted) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil('/login', (route) => false);
          }
        } on FirebaseAuthException catch (e) {
          if (e.code == 'requires-recent-login' && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'For security, please sign out and sign back in before deleting your account.',
                ),
              ),
            );
          }
        }
      }
    });
  }

  void _showBottomSheet(String title, List<_LegalSection> sections) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 8,
                  ),
                  child: Text(
                    title,
                    style: AppTheme.heading24.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Divider(),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(24),
                    physics: const BouncingScrollPhysics(),
                    itemCount: sections.length,
                    itemBuilder: (context, i) {
                      final s = sections[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.heading,
                              style: AppTheme.label16.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.body,
                              style: AppTheme.caption14.copyWith(
                                height: 1.5,
                                color: AppTheme.textPrimary.withValues(
                                  alpha: 0.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
    );
  }

  // ── Build ──

  @override
  Widget build(BuildContext context) {
    final avatar = _avatars[_avatarIndex.clamp(0, _avatars.length - 1)];

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: PremiumHeader(
        title: 'Settings',
        onBack: () => Navigator.pop(context),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Body ──
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                children: [
                  // ─── Profile Card ───
                  _buildCard(
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap:
                              (_user != null && !_user.isAnonymous)
                                  ? _showAvatarPicker
                                  : null,
                          child: Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: avatar.color.withValues(alpha: 0.3),
                                    width: 3,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 42,
                                  backgroundColor: avatar.color.withValues(
                                    alpha: 0.12,
                                  ),
                                  child: Icon(
                                    avatar.icon,
                                    color: avatar.color,
                                    size: 36,
                                  ),
                                ),
                              ),
                              if (_user != null && !_user.isAnonymous)
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      color: AppTheme.primaryBlue,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Ionicons.camera,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        GestureDetector(
                          onTap:
                              (_user != null && !_user.isAnonymous)
                                  ? _showEditNameDialog
                                  : null,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _displayName,
                                style: AppTheme.heading24.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (_user != null && !_user.isAnonymous) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryBlue.withValues(
                                      alpha: 0.1,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Ionicons.create_outline,
                                    size: 18,
                                    color: AppTheme.primaryBlue,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (_email.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            _email,
                            style: AppTheme.caption14.copyWith(fontSize: 13),
                          ),
                        ],
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  _sectionLabel('NOTIFICATIONS'),
                  const SizedBox(height: 8),
                  _buildCard(
                    child: Column(
                      children: [
                        _buildToggleTile(
                          icon: Ionicons.notifications_outline,
                          iconColor: const Color(0xFFF59E0B),
                          title: 'Daily Mood Reminder',
                          subtitle: 'Get reminded to log your mood',
                          value: _moodReminder,
                          onChanged: (v) {
                            setState(() => _moodReminder = v);
                            _saveToggle('notif_mood_reminder', v);
                            _scheduleMoodReminder();
                          },
                          hasTimePicker: _moodReminder,
                          time: _moodReminderTime,
                          onTimeTap: () => _selectTime(context, true),
                        ),
                        Divider(height: 1, color: Colors.grey.shade100),
                        _buildToggleTile(
                          icon: Ionicons.leaf_outline,
                          iconColor: const Color(0xFF22C55E),
                          title: 'Breathing Reminders',
                          subtitle: 'Reminders for breathing exercises',
                          value: _breathingReminder,
                          onChanged: (v) {
                            setState(() => _breathingReminder = v);
                            _saveToggle('notif_breathing', v);
                            _scheduleBreathingReminder();
                          },
                          hasTimePicker: _breathingReminder,
                          time: _breathingReminderTime,
                          onTimeTap: () => _selectTime(context, false),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  _sectionLabel('PRIVACY & LEGAL'),
                  const SizedBox(height: 8),
                  _buildCard(
                    child: Column(
                      children: [
                        _buildNavTile(
                          icon: Ionicons.shield_checkmark_outline,
                          iconColor: const Color(0xFF6366F1),
                          title: 'Privacy Policy',
                          onTap:
                              () => _showBottomSheet(
                                'Privacy Policy',
                                _privacySections,
                              ),
                        ),
                        Divider(height: 1, color: Colors.grey.shade100),
                        _buildNavTile(
                          icon: Ionicons.document_text_outline,
                          iconColor: const Color(0xFF0EA5E9),
                          title: 'Terms & Conditions',
                          onTap:
                              () => _showBottomSheet(
                                'Terms & Conditions',
                                _termsSections,
                              ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  _sectionLabel('ABOUT REMIND'),
                  const SizedBox(height: 8),
                  _buildCard(
                    child: Column(
                      children: [
                        _buildNavTile(
                          icon: Ionicons.information_circle_outline,
                          iconColor: AppTheme.primaryBlue,
                          title: 'How ReMind Works',
                          onTap:
                              () => _showBottomSheet(
                                'How ReMind Works',
                                _aboutSections,
                              ),
                        ),
                        Divider(height: 1, color: Colors.grey.shade100),
                        _buildStaticTile(
                          icon: Ionicons.code_slash_outline,
                          iconColor: const Color(0xFF8B5CF6),
                          title: 'App Version',
                          trailing: 'v1.0.0',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),
                  _sectionLabel('ACCOUNT ACTIONS'),
                  const SizedBox(height: 8),

                  // ─── Sign Out + Delete ───
                  _buildCard(
                    child: Column(
                      children: [
                        _buildNavTile(
                          icon: Ionicons.log_out_outline,
                          iconColor: _dangerRed,
                          title: 'Sign Out',
                          titleColor: _dangerRed,
                          onTap: _showLogoutDialog,
                        ),
                        if (_user != null && !_user.isAnonymous) ...[
                          Divider(height: 1, color: Colors.grey.shade100),
                          _buildNavTile(
                            icon: Ionicons.trash_outline,
                            iconColor: _dangerRed,
                            title: 'Delete Account',
                            titleColor: _dangerRed,
                            onTap: _showDeleteAccountDialog,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Reusable Tile Builders ──

  Widget _sectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: AppTheme.tiny12.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
          color: AppTheme.textSecondary,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(16), child: child),
    );
  }

  Widget _buildToggleTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool hasTimePicker = false,
    TimeOfDay? time,
    VoidCallback? onTimeTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTheme.label16.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTheme.tiny12.copyWith(
                        color: AppTheme.textSecondary.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: value,
                onChanged: onChanged,
                activeTrackColor: AppTheme.primaryBlue,
              ),
            ],
          ),
          if (hasTimePicker && time != null) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: onTimeTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.primaryBlue.withValues(alpha: 0.15),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Reminder Time',
                      style: AppTheme.caption14.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          time.format(context),
                          style: AppTheme.label16.copyWith(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Ionicons.time_outline,
                          size: 16,
                          color: AppTheme.primaryBlue,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNavTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    Color? titleColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.label16.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: titleColor ?? AppTheme.textPrimary,
                  ),
                ),
              ),
              Icon(
                Ionicons.chevron_forward,
                size: 18,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStaticTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: AppTheme.label16.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            trailing,
            style: AppTheme.caption14.copyWith(
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Data Models ──

class _AvatarOption {
  final IconData icon;
  final Color color;
  const _AvatarOption(this.icon, this.color);
}

class _LegalSection {
  final String heading;
  final String body;
  const _LegalSection(this.heading, this.body);
}

// ── Content Data ──

const List<_LegalSection> _privacySections = [
  _LegalSection(
    '1. Data Collection',
    'ReMind collects only the information necessary to provide you with a personalized wellness experience. This includes your display name, email address, mood logs, journal entries, and breathing session data.',
  ),
  _LegalSection(
    '2. Data Storage',
    'For logged-in users, data is securely stored using Firebase Realtime Database with encryption in transit and at rest. For anonymous users, data is stored locally on your device and is never uploaded to any server.',
  ),
  _LegalSection(
    '3. Private Chat Sessions',
    'Conversations marked as "Private" with the AI companion are processed in real-time and are never saved to any database. Once you close a private session, the conversation is permanently gone.',
  ),
  _LegalSection(
    '4. Third-Party Sharing',
    'We do not sell, trade, or share your personal data with any third parties. Your wellness journey is entirely private.',
  ),
  _LegalSection(
    '5. Data Deletion',
    'You may request deletion of all your data at any time by contacting our support team. Upon account deletion, all associated data is permanently removed from our servers.',
  ),
  _LegalSection(
    '6. Analytics',
    'We collect anonymous usage analytics to improve the app experience. These analytics contain no personally identifiable information.',
  ),
];

const List<_LegalSection> _termsSections = [
  _LegalSection(
    '1. Acceptance of Terms',
    'By accessing and using ReMind, you accept and agree to be bound by the terms and provision of this agreement. ReMind is designed for personal wellness and is not a substitute for professional medical advice, diagnosis, or treatment.',
  ),
  _LegalSection(
    '2. Medical Disclaimer',
    'ReMind is a supportive tool, NOT a medical device or therapy service. Always seek the advice of your physician or other qualified health provider with any questions you may have regarding a medical or mental health condition. In case of an emergency, immediately call your local emergency services.',
  ),
  _LegalSection(
    '3. User Data & Privacy',
    'Your privacy is critically important. We store journal entries and mood logs securely. For anonymous sessions, data is stored locally on your device. For logged-in sessions, data is securely synced to Firebase. Private chats with the AI companion are never saved.',
  ),
  _LegalSection(
    '4. AI Companion Usage',
    'Interactions with the ReMind Companion are generated by artificial intelligence. While we strive for empathetic and helpful responses, the AI may produce inaccurate or unhelpful information. Do not rely on it for medical or critical life decisions.',
  ),
  _LegalSection(
    '5. User Conduct',
    'You agree not to use the app for any unlawful purpose or in any way that could damage, disable, overburden, or impair the service. Respectful use of the AI companion is required.',
  ),
];

const List<_LegalSection> _aboutSections = [
  _LegalSection(
    'Mood Tracking',
    'Log your daily mood using an intuitive slider. ReMind tracks your emotional patterns over time and provides personalized stress-level insights (Low, Moderate, High) to help you understand your mental well-being trends.',
  ),
  _LegalSection(
    '4-7-8 Breathing Exercise',
    'A clinically-backed technique where you inhale for 4 seconds, hold for 7 seconds, and exhale for 8 seconds. This activates your parasympathetic nervous system, reducing heart rate and promoting deep relaxation. Ideal for anxiety relief and better sleep.',
  ),
  _LegalSection(
    'Box Breathing',
    'Used by Navy SEALs and first responders, this technique involves equal 4-second phases of inhale, hold, exhale, and hold. It stabilizes your autonomic nervous system, improves focus, and reduces acute stress responses.',
  ),
  _LegalSection(
    '5-4-3-2-1 Grounding',
    'A sensory awareness technique that helps you reconnect with the present moment. You identify 5 things you see, 4 you touch, 3 you hear, 2 you smell, and 1 you taste. Effective for managing panic attacks and dissociation.',
  ),
  _LegalSection(
    'DASS-21 Assessment',
    'A clinically validated 21-question self-report instrument that measures three dimensions: Depression, Anxiety, and Stress. Your results are scored and categorized to give you an evidence-based snapshot of your current mental health.',
  ),
  _LegalSection(
    'AI Companion',
    'An empathetic AI chat companion trained for emotional support. It provides a safe, judgment-free space to express your feelings, offers coping strategies, and can guide you through exercises. Private mode ensures conversations are never stored.',
  ),
  _LegalSection(
    'Journal & Gratitude',
    'Write freely in your personal journal or use guided gratitude prompts. Journaling is scientifically linked to improved emotional processing, reduced anxiety, and better self-awareness.',
  ),
  _LegalSection(
    'Resilience Training',
    'Cognitive reframing exercises that help you challenge negative thought patterns and build mental strength. Learn to transform stressful situations into growth opportunities.',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
// Custom Time Picker Helpers
// ─────────────────────────────────────────────────────────────────────────────

/// A simple +/- spinner for hour or minute selection.
/// Uses no animations and has no layout constraints issues.
class _TimeSpinner extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final String label;
  final bool padZero;
  final ValueChanged<int> onChanged;

  const _TimeSpinner({
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.onChanged,
    this.padZero = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        IconButton(
          onPressed: () {
            final next = value >= max ? min : value + 1;
            onChanged(next);
          },
          icon: const Icon(Icons.keyboard_arrow_up_rounded),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 36),
          color: const Color(0xFF5B8FD8),
        ),
        Text(
          padZero ? value.toString().padLeft(2, '0') : value.toString(),
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2D3142),
          ),
        ),
        IconButton(
          onPressed: () {
            final prev = value <= min ? max : value - 1;
            onChanged(prev);
          },
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 36),
          color: const Color(0xFF5B8FD8),
        ),
      ],
    );
  }
}

/// AM / PM toggle button.
class _AmPmButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _AmPmButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF5B8FD8) : const Color(0xFFF0F4FF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : const Color(0xFF5B8FD8),
          ),
        ),
      ),
    );
  }
}
