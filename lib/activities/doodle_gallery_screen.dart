import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ionicons/ionicons.dart';
import '../services/doodle_storage_service.dart';
import '../core/utils/dialog_utils.dart';
import 'doodle_screen.dart';
import '../core/utils/premium_header.dart';

class DoodleGalleryScreen extends StatefulWidget {
  const DoodleGalleryScreen({super.key});

  @override
  State<DoodleGalleryScreen> createState() => _DoodleGalleryScreenState();
}

class _DoodleGalleryScreenState extends State<DoodleGalleryScreen>
    with SingleTickerProviderStateMixin {
  static const _bg = Color(0xFFF8FAFC);
  static const _blue = Color(0xFF5B8FD8);

  late final TabController _tabController;
  List<DoodleRecord> _all = [];
  bool _isLoading = true;

  bool get _isAnonymous => DoodleStorageService.isAnonymous;
  bool _bannerDismissed = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final records = await DoodleStorageService.loadAllDoodles();
    if (mounted) {
      setState(() {
        _all = records;
        _isLoading = false;
      });
    }
  }

  List<DoodleRecord> get _active => _all.where((r) => !r.isDeleted).toList();
  List<DoodleRecord> get _deleted => _all.where((r) => r.isDeleted).toList();

  // ── Actions ──────────────────────────────────────────────────────────────

  Future<void> _softDelete(DoodleRecord record) async {
    await DoodleStorageService.deleteDoodle(record.id);
    setState(() {
      final idx = _all.indexWhere((r) => r.id == record.id);
      if (idx != -1) _all[idx] = record.copyWith(isDeleted: true);
    });
    if (!mounted) return;
    _showUndoToast(record);
  }

  void _showUndoToast(DoodleRecord record) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF2D3142),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Artwork moved to trash',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
            GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                _restore(record);
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  'UNDO',
                  style: TextStyle(
                    color: _blue,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _restore(DoodleRecord record) async {
    HapticFeedback.lightImpact();
    await DoodleStorageService.restoreDoodle(record.id);
    setState(() {
      final idx = _all.indexWhere((r) => r.id == record.id);
      if (idx != -1) _all[idx] = record.copyWith(isDeleted: false);
    });
  }

  Future<void> _permanentDelete(DoodleRecord record) async {
    final confirmed = await DialogUtils.showCustomDialog(
      context: context,
      title: 'Delete Forever?',
      message: 'This artwork will be permanently deleted and cannot be recovered.',
      confirmLabel: 'Delete Forever',
      confirmColor: Colors.redAccent,
      icon: Ionicons.trash_outline,
      iconColor: Colors.redAccent,
    );
    if (confirmed != true) return;
    await DoodleStorageService.permanentlyDeleteDoodle(record.id);
    setState(() => _all.removeWhere((r) => r.id == record.id));
  }

  void _openForEditing(DoodleRecord record) {
    final decoded = jsonDecode(record.data) as List<dynamic>;
    final points =
        decoded.map((m) {
          if (m == null) return null;
          return DoodlePoint.fromMap(Map<String, dynamic>.from(m as Map));
        }).toList();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder:
            (_) =>
                DoodleScreen(initialPoints: points, editingRecordId: record.id),
      ),
    );
  }

  // ── UI ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          const PremiumHeader(title: 'My Artwork'),
          _buildTabBar(),
          if (_isAnonymous && !_bannerDismissed) _buildAnonBanner(),
          Expanded(
            child:
                _isLoading
                    ? const Center(
                      child: CircularProgressIndicator(color: _blue),
                    )
                    : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildGrid(_active, isTrash: false),
                        _buildGrid(_deleted, isTrash: true),
                      ],
                    ),
          ),
        ],
      ),
    );
  }


  Widget _buildAnonBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CD),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFFFD700).withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Ionicons.warning_outline,
            color: Color(0xFF856404),
            size: 20,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'You\'re browsing anonymously. Your artwork is saved locally on this device only. Sign in to back up to the cloud.',
              style: TextStyle(
                color: Color(0xFF856404),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _bannerDismissed = true),
            child: const Icon(
              Icons.close_rounded,
              color: Color(0xFF856404),
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        labelColor: _blue,
        unselectedLabelColor: Colors.black45,
        indicatorColor: _blue,
        indicatorWeight: 2.5,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        tabs: [
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Ionicons.images_outline, size: 16),
                const SizedBox(width: 6),
                Text('Saved (${_active.length})'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Ionicons.trash_outline, size: 16),
                const SizedBox(width: 6),
                Text('Trash (${_deleted.length})'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(List<DoodleRecord> records, {required bool isTrash}) {
    if (records.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isTrash ? Ionicons.trash_outline : Ionicons.brush_outline,
              size: 56,
              color: Colors.black12,
            ),
            const SizedBox(height: 16),
            Text(
              isTrash ? 'Trash is empty' : 'No artwork saved yet',
              style: const TextStyle(
                color: Colors.black38,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (!isTrash) ...[
              const SizedBox(height: 8),
              const Text(
                'Go draw something and save it!',
                style: TextStyle(color: Colors.black26, fontSize: 13),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: _blue,
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.85,
        ),
        itemCount: records.length,
        itemBuilder:
            (_, i) =>
                isTrash
                    ? _TrashCard(
                      record: records[i],
                      onRestore: () => _restore(records[i]),
                      onDelete: () => _permanentDelete(records[i]),
                    )
                    : _ArtworkCard(
                      record: records[i],
                      onTap: () => _openForEditing(records[i]),
                      onDelete: () => _softDelete(records[i]),
                    ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Artwork card (saved tab)
// ─────────────────────────────────────────────────────────────────────────────

class _ArtworkCard extends StatelessWidget {
  final DoodleRecord record;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _ArtworkCard({
    required this.record,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: _DoodleThumbnail(encodedData: record.data),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _formatDate(record.timestamp),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: onDelete,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Ionicons.trash_outline,
                        size: 24,
                        color: Colors.redAccent,
                      ),
                    ),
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

// ─────────────────────────────────────────────────────────────────────────────
// Trash card
// ─────────────────────────────────────────────────────────────────────────────

class _TrashCard extends StatelessWidget {
  final DoodleRecord record;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  const _TrashCard({
    required this.record,
    required this.onRestore,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _DoodleThumbnail(encodedData: record.data),
                  Container(
                    color: Colors.white.withValues(alpha: 0.5),
                  ), // dimmed
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: onRestore,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF5B8FD8).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Text(
                          'Restore',
                          style: TextStyle(
                            color: Color(0xFF5B8FD8),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Ionicons.trash_outline,
                      size: 20,
                      color: Colors.redAccent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Thumbnail painter
// ─────────────────────────────────────────────────────────────────────────────

class _DoodleThumbnail extends StatefulWidget {
  final String encodedData;
  const _DoodleThumbnail({required this.encodedData});

  @override
  State<_DoodleThumbnail> createState() => _DoodleThumbnailState();
}

class _DoodleThumbnailState extends State<_DoodleThumbnail> {
  late final DrawingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = DrawingController([]);
    _decode();
  }

  @override
  void didUpdateWidget(_DoodleThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.encodedData != widget.encodedData) {
      _decode();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _decode() {
    try {
      final decoded = jsonDecode(widget.encodedData) as List<dynamic>;
      _controller.points.clear();
      _controller.points.addAll(
          decoded.map((m) {
            if (m == null) return null;
            return DoodlePoint.fromMap(Map<String, dynamic>.from(m as Map));
          }).toList()
      );
    } catch (_) {
      _controller.points.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(painter: DoodlePainter(controller: _controller)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper
// ─────────────────────────────────────────────────────────────────────────────

String _formatDate(int timestamp) {
  final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
  final now = DateTime.now();
  if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return 'Today $h:$m';
  }
  return '${dt.day}/${dt.month}/${dt.year}';
}
