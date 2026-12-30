import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ionicons/ionicons.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../services/doodle_storage_service.dart';
import '../core/utils/dialog_utils.dart';
import 'doodle_gallery_screen.dart';
import '../core/utils/premium_header.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class DoodleScreen extends StatefulWidget {
  /// Pre-load existing strokes for editing. Pass null to start blank.
  final List<DoodlePoint?> initialPoints;

  /// If provided, saving will update this record instead of creating a new one.
  final String? editingRecordId;

  const DoodleScreen({
    super.key,
    this.initialPoints = const [],
    this.editingRecordId,
  });

  @override
  State<DoodleScreen> createState() => _DoodleScreenState();
}

class _DoodleScreenState extends State<DoodleScreen> {
  late final DrawingController _controller;
  Color selectedColor = const Color(0xFF5B8FD8);
  double strokeWidth = 5.0;
  BrushType selectedBrush = BrushType.normal;
  bool isSaving = false;
  bool _bannerDismissed = false;

  // ── Draft auto-save ─────────────────────────────────────────────────────
  static const String _draftKey = 'doodle_draft';
  static const _secureStorage = FlutterSecureStorage();
  Timer? _draftDebounce;

  bool get _isAnonymous => DoodleStorageService.isAnonymous;

  /// Convenience accessor used by save/undo/gallery.
  List<DoodlePoint?> get points => _controller.points;

  final List<Color> palette = const [
    Color(0xFF5B8FD8),
    Color(0xFFFF6B6B),
    Color(0xFFA8D5BA),
    Color(0xFFFFD93D),
    Color(0xFF2D3142),
  ];

  @override
  void initState() {
    super.initState();
    // If opening fresh (no initial points and not editing), try restoring draft
    if (widget.initialPoints.isEmpty && widget.editingRecordId == null) {
      _controller = DrawingController([]);
      _restoreDraft();
    } else {
      _controller = DrawingController(
        List<DoodlePoint?>.from(widget.initialPoints),
      );
    }
  }

  @override
  void dispose() {
    _draftDebounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // ── Draft persistence ───────────────────────────────────────────────────

  /// Save current strokes as a draft (debounced, non-blocking).
  void _saveDraft() {
    _draftDebounce?.cancel();
    _draftDebounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        if (points.isEmpty) {
          await _secureStorage.delete(key: _draftKey);
          return;
        }
        final encoded = jsonEncode(points.map((p) => p?.toMap()).toList());
        await _secureStorage.write(key: _draftKey, value: encoded);
      } catch (_) {
        // Draft save is best-effort, never crash
      }
    });
  }

  /// Restore a previously auto-saved draft.
  Future<void> _restoreDraft() async {
    try {
      final raw = await _secureStorage.read(key: _draftKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      final restored = decoded.map((m) {
        if (m == null) return null;
        return DoodlePoint.fromMap(Map<String, dynamic>.from(m as Map));
      }).toList();
      if (restored.isNotEmpty && mounted) {
        _controller.points.addAll(restored);
        _controller.rebuildStrokes();
        setState(() {});
      }
    } catch (_) {
      // Corrupt draft — ignore silently
    }
  }

  /// Clear the draft after an explicit save.
  Future<void> _clearDraft() async {
    try {
      await _secureStorage.delete(key: _draftKey);
    } catch (_) {}
  }

  // ── Save ─────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (isSaving) return;
    if (points.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nothing to save — draw something first!'),
        ),
      );
      return;
    }

    setState(() => isSaving = true);
    try {
      final encoded = jsonEncode(points.map((p) => p?.toMap()).toList());

      if (widget.editingRecordId != null) {
        await DoodleStorageService.updateDoodle(
          widget.editingRecordId!,
          encoded,
        );
      } else {
        await DoodleStorageService.saveDoodle(encoded);
      }

      // Clear the draft after a successful explicit save
      await _clearDraft();

      if (mounted) {
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isAnonymous ? 'Artwork saved locally' : 'Artwork saved to cloud',
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            ),
            backgroundColor: const Color(0xFF2D3142),
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Save error: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Failed to save artwork')));
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  // ── Color picker ─────────────────────────────────────────────────────────

  void _openColorPicker() {
    DialogUtils.showCustomDialog(
      context: context,
      title: 'Pick a Color',
      message: 'Choose a custom color for your brush.',
      confirmLabel: 'Select',
      icon: Ionicons.color_palette_outline,
      content: SingleChildScrollView(
        child: ColorPicker(
          pickerColor: selectedColor,
          onColorChanged: (c) => setState(() => selectedColor = c),
          displayThumbColor: true,
          pickerAreaHeightPercent: 0.7,
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          PremiumHeader(
            title: 'Creative Space',
            actions: [
              IconButton(
                icon: const Icon(Ionicons.images_outline, size: 22),
                tooltip: 'My Artwork',
                onPressed: () {
                  // pushReplacement: no stack buildup. Draft auto-save
                  // preserves any unsaved strokes to SharedPreferences.
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DoodleGalleryScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          if (_isAnonymous && !_bannerDismissed) _buildAnonBanner(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: _buildDrawingBoard(),
            ),
          ),
          _buildToolPanel(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  // ── Anonymous banner ──────────────────────────────────────────────────────

  Widget _buildAnonBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFFD700).withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Ionicons.warning_outline,
            color: Color(0xFF856404),
            size: 18,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'You\'re anonymous — artwork saves to this device only. Sign in to back up to the cloud.',
              style: TextStyle(
                color: Color(0xFF856404),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _bannerDismissed = true),
            child: const Icon(
              Icons.close_rounded,
              color: Color(0xFF856404),
              size: 16,
            ),
          ),
        ],
      ),
    );
  }

  // ── Drawing board ─────────────────────────────────────────────────────────
  // RepaintBoundary isolates the canvas from the rest of the widget tree so
  // Flutter only repaints the canvas, not the whole screen, keeping the UI
  // thread free and both performance bars green.

  Widget _buildDrawingBoard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: GestureDetector(
          onPanUpdate: (details) {
            final pts = _controller.points;
            if (pts.isNotEmpty && pts.last != null) {
              final last = pts.last!.offset;
              final current = details.localPosition;
              if ((last - current).distanceSquared < 4) return;
            }
            // NO setState — only the canvas repaints via ChangeNotifier.
            _controller.addPoint(
              DoodlePoint(
                offset: details.localPosition,
                color: selectedColor,
                strokeWidth: strokeWidth,
                brushType: selectedBrush,
              ),
            );
          },
          onPanEnd: (_) {
            _controller.endStroke();
            _saveDraft(); // auto-save draft after each stroke
          },
          child: RepaintBoundary(
            child: CustomPaint(
              painter: DoodlePainter(controller: _controller),
              size: Size.infinite,
            ),
          ),
        ),
      ),
    );
  }

  // ── Tool panel ────────────────────────────────────────────────────────────

  Widget _buildToolPanel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E212D),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      ...palette.map(
                        (color) => Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: _colorOption(color),
                        ),
                      ),
                      _customColorButton(),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _eraserOption(),
                  const SizedBox(width: 8),
                  _toolButton(
                    icon: Ionicons.arrow_undo_outline,
                    color: Colors.white54,
                    onTap: _undo,
                  ),
                  const SizedBox(width: 8),
                  _toolButton(
                    icon: Ionicons.trash_outline,
                    color: const Color(0xFFFF6B6B),
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      _controller.clear();
                      _saveDraft(); // auto-save empty state
                      setState(() {});
                    },
                  ),
                  const SizedBox(width: 8),
                  _toolButton(
                    icon:
                        isSaving
                            ? Icons.hourglass_top_rounded
                            : Ionicons.cloud_upload_outline,
                    color: const Color(0xFF5B8FD8),
                    onTap: _save,
                    isPrimary: true,
                    isLoading: isSaving,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildBrushSelector(),
          const SizedBox(height: 16),
          _buildSizeSlider(),
        ],
      ),
    ),
  );
}

  void _undo() {
    if (points.isEmpty) return;
    HapticFeedback.lightImpact();
    _controller.undo();
    _saveDraft(); // auto-save after undo
    // setState only to update the UI (undo button state etc), NOT for painting.
    setState(() {});
  }

  // ── Palette & brush widgets ───────────────────────────────────────────────

  Widget _customColorButton() {
    return GestureDetector(
      onTap: _openColorPicker,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const SweepGradient(
            colors: [
              Colors.red,
              Colors.yellow,
              Colors.green,
              Colors.cyan,
              Colors.blue,
              Colors.purple,
              Colors.red,
            ],
          ),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: const Icon(Ionicons.add, size: 14, color: Colors.white),
      ),
    );
  }

  Widget _eraserOption() {
    final isEraser = selectedColor == Colors.white;
    return GestureDetector(
      onTap: () => setState(() => selectedColor = Colors.white),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color:
              isEraser
                  ? Colors.white.withValues(alpha: 0.2)
                  : Colors.white.withValues(alpha: 0.05),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.cleaning_services_rounded,
          color: Colors.white,
          size: 18,
        ),
      ),
    );
  }

  Widget _toolButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool isPrimary = false,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isPrimary ? color : color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border:
              isPrimary
                  ? null
                  : Border.all(color: color.withValues(alpha: 0.3), width: 1),
        ),
        child:
            isLoading
                ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                : Icon(icon, color: isPrimary ? Colors.white : color, size: 18),
      ),
    );
  }

  Widget _buildBrushSelector() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        _brushOption(BrushType.normal, Ionicons.pencil, 'Pen'),
        _brushOption(BrushType.marker, Ionicons.brush, 'Marker'),
        _brushOption(BrushType.neon, Ionicons.flash, 'Neon'),
      ],
    );
  }

  Widget _brushOption(BrushType type, IconData icon, String label) {
    final isSelected = selectedBrush == type;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => selectedBrush = type);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? const Color(0xFF5B8FD8)
                  : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSizeSlider() {
    return SizedBox(
      height: 24,
      child: Row(
        children: [
          const Icon(Ionicons.ellipse, color: Colors.white24, size: 8),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: const Color(0xFF5B8FD8),
                inactiveTrackColor: Colors.white10,
                thumbColor: Colors.white,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                trackHeight: 3,
              ),
              child: Slider(
                value: strokeWidth,
                min: 2,
                max: 30,
                onChanged: (val) => setState(() => strokeWidth = val),
              ),
            ),
          ),
          const Icon(Ionicons.ellipse, color: Colors.white, size: 14),
        ],
      ),
    );
  }

  Widget _colorOption(Color color) {
    final isSelected = selectedColor == color;
    return GestureDetector(
      onTap: () => setState(() => selectedColor = color),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: isSelected ? 24 : 20,
        height: isSelected ? 24 : 20,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: isSelected ? 2 : 0),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 8,
                    ),
                  ]
                  : [],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Data model
// ─────────────────────────────────────────────────────────────────────────────

enum BrushType { normal, neon, marker }

class DoodlePoint {
  final Offset offset;
  final Color color;
  final double strokeWidth;
  final BrushType brushType;

  const DoodlePoint({
    required this.offset,
    required this.color,
    required this.strokeWidth,
    required this.brushType,
  });

  Map<String, dynamic> toMap() => {
    'x': offset.dx,
    'y': offset.dy,
    'color': color.toARGB32(),
    'strokeWidth': strokeWidth,
    'brushType': brushType.index,
  };

  factory DoodlePoint.fromMap(Map<String, dynamic> map) => DoodlePoint(
    offset: Offset((map['x'] as num).toDouble(), (map['y'] as num).toDouble()),
    color: Color(map['color'] as int),
    strokeWidth: (map['strokeWidth'] as num).toDouble(),
    brushType: BrushType.values[map['brushType'] as int],
  );
}

/// Represents a completed or active stroke with its path and paint settings.
class DoodleStroke {
  final Path path;
  final Color color;
  final double strokeWidth;
  final BrushType brushType;

  DoodleStroke({
    required this.path,
    required this.color,
    required this.strokeWidth,
    required this.brushType,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Drawing controller — drives repaints WITHOUT widget rebuilds
// ─────────────────────────────────────────────────────────────────────────────

class DrawingController extends ChangeNotifier {
  /// Raw points for saving/loading.
  final List<DoodlePoint?> points;

  /// Optimized stroke objects for fast painting.
  final List<DoodleStroke> strokes = [];

  DrawingController(this.points) {
    _rebuildStrokes();
  }

  /// Public entry point for external callers (e.g. draft restore).
  void rebuildStrokes() => _rebuildStrokes();

  void _rebuildStrokes() {
    strokes.clear();
    if (points.isEmpty) return;

    int i = 0;
    while (i < points.length) {
      if (points[i] == null) {
        i++;
        continue;
      }

      final first = points[i]!;
      final path = Path()..moveTo(first.offset.dx, first.offset.dy);

      i++;
      while (i < points.length && points[i] != null) {
        path.lineTo(points[i]!.offset.dx, points[i]!.offset.dy);
        i++;
      }

      strokes.add(
        DoodleStroke(
          path: path,
          color: first.color,
          strokeWidth: first.strokeWidth,
          brushType: first.brushType,
        ),
      );
    }
  }

  /// Add a point during active drawing.
  void addPoint(DoodlePoint point) {
    if (points.isEmpty || points.last == null) {
      // Start a new stroke
      final path = Path()..moveTo(point.offset.dx, point.offset.dy);
      strokes.add(
        DoodleStroke(
          path: path,
          color: point.color,
          strokeWidth: point.strokeWidth,
          brushType: point.brushType,
        ),
      );
    } else {
      // Append to the current active stroke's path
      strokes.last.path.lineTo(point.offset.dx, point.offset.dy);
    }

    points.add(point);
    notifyListeners();
  }

  void endStroke() {
    points.add(null);
    // Path is already complete in 'strokes.last'
    notifyListeners();
  }

  void undo() {
    if (points.isEmpty) return;
    if (points.last == null) points.removeLast();
    while (points.isNotEmpty && points.last != null) {
      points.removeLast();
    }
    _rebuildStrokes();
    notifyListeners();
  }

  void clear() {
    points.clear();
    strokes.clear();
    notifyListeners();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Painter — uses the controller as its repaint listenable
// ─────────────────────────────────────────────────────────────────────────────

class DoodlePainter extends CustomPainter {
  final DrawingController controller;

  DoodlePainter({required this.controller}) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in controller.strokes) {
      final path = stroke.path;
      final brushType = stroke.brushType;
      final color = stroke.color;
      final width = stroke.strokeWidth;

      switch (brushType) {
        case BrushType.neon:
          // Glow layer
          canvas.drawPath(
            path,
            Paint()
              ..color = color
              ..strokeWidth = width
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..style = PaintingStyle.stroke
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0),
          );
          // Core layer
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.white
              ..strokeWidth = width * 0.3
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..style = PaintingStyle.stroke,
          );
          break;

        case BrushType.marker:
          // Translucent stroke — no saveLayer needed for single path draw!
          canvas.drawPath(
            path,
            Paint()
              ..color = color.withValues(alpha: 0.45)
              ..strokeWidth = width * 1.8
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..style = PaintingStyle.stroke,
          );
          break;

        case BrushType.normal:
          canvas.drawPath(
            path,
            Paint()
              ..color = color
              ..strokeWidth = width
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..style = PaintingStyle.stroke,
          );
          break;
      }
    }
  }

  @override
  bool shouldRepaint(DoodlePainter oldDelegate) => false;
  // ^ shouldRepaint is not needed because we use `repaint: controller`.
  // The ChangeNotifier drives repaints directly.
}
