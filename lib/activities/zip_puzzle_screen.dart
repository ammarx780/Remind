import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ionicons/ionicons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/premium_header.dart';

// ── Firebase helper ──────────────────────────────────────────────────────────
DatabaseReference _zipDbRef(String path) => FirebaseDatabase.instanceFor(
  app: FirebaseDatabase.instance.app,
  databaseURL:
      const String.fromEnvironment('FIREBASE_DATABASE_URL'),
).ref(path);

bool get _zipIsLoggedIn {
  final u = FirebaseAuth.instance.currentUser;
  return u != null && !u.isAnonymous;
}

String? get _zipUid => FirebaseAuth.instance.currentUser?.uid;

// ── Core Data Structures ─────────────────────────────────────────────────────

class ZipPoint {
  final int y;
  final int x;
  const ZipPoint(this.y, this.x);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ZipPoint &&
          runtimeType == other.runtimeType &&
          y == other.y &&
          x == other.x;

  @override
  int get hashCode => y.hashCode ^ x.hashCode;

  @override
  String toString() => '$y,$x';
}

class _PuzzleData {
  final Map<ZipPoint, int> waypoints;
  final Set<ZipPoint> barriers;
  final int maxVal;
  final int gridSize;
  final List<ZipPoint> solution;
  final String patternHash;

  _PuzzleData({
    required this.waypoints,
    required this.barriers,
    required this.maxVal,
    required this.gridSize,
    required this.solution,
    required this.patternHash,
  });
}

class _GeneratorParams {
  final int gridSize;
  final int seed;
  final Set<String> avoidPatterns;
  final bool isEasy;

  _GeneratorParams({
    required this.gridSize,
    required this.seed,
    required this.avoidPatterns,
    this.isEasy = false,
  });
}

class _SolverParams {
  final List<ZipPoint> currentPath;
  final Map<ZipPoint, int> waypoints;
  final Set<ZipPoint> barriers;
  final int maxVal;
  final int gridSize;

  _SolverParams({
    required this.currentPath,
    required this.waypoints,
    required this.barriers,
    required this.maxVal,
    required this.gridSize,
  });
}

// ── Main Screen ──────────────────────────────────────────────────────────────

class ZipPuzzleScreen extends StatefulWidget {
  const ZipPuzzleScreen({super.key});

  @override
  State<ZipPuzzleScreen> createState() => _ZipPuzzleScreenState();
}

class _ZipPuzzleScreenState extends State<ZipPuzzleScreen>
    with TickerProviderStateMixin {
  // ── Core Game State ────────────────────────────────────────────────────────
  int gridSize = 4;
  int totalScore = 0;
  int currentLevel = 1;
  int pointsForCurrentLevel = 5;

  Map<ZipPoint, int> waypoints = {};
  Set<ZipPoint> barriers = {};
  List<ZipPoint> solution = [];

  List<ZipPoint> path = [];
  bool isDrawing = false;
  int maxVal = 0;
  bool isLocked = false;
  bool isLoading = false;
  String message = '';
  Color messageColor = AppTheme.textSecondary;
  ZipPoint? hintPoint;
  double hintRotation = 0.0;

  // ── Level Metrics ──────────────────────────────────────────────────────────
  DateTime? levelStartTime;
  Duration? timeTaken;
  int hintsUsed = 0;

  // ── Hint Cooldown ──────────────────────────────────────────────────────────
  int hintCooldownSeconds = 0;
  Timer? _hintCooldownTimer;

  // ── Pattern Deduplication ──────────────────────────────────────────────────
  final Set<String> _recentPatterns = {};
  static const int maxPatternMemory = 15;

  // ── Animations ─────────────────────────────────────────────────────────────
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;
  late AnimationController _overlayController;
  static const _secureStorage = FlutterSecureStorage();

  // ── Initialization ─────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadProgress().then((_) => startNewLevel());
  }

  void _initAnimations() {
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..repeat(reverse: true);

    _bounceAnimation = Tween<double>(
      begin: -5,
      end: 5,
    ).animate(_bounceController);

    _overlayController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    _overlayController.dispose();
    _hintCooldownTimer?.cancel();
    super.dispose();
  }

  // ── Data Persistence ───────────────────────────────────────────────────────

  Future<void> _loadProgress() async {
    int score = 0;
    int level = 1;

    if (_zipIsLoggedIn && _zipUid != null) {
      try {
        final scoreSnap =
            await _zipDbRef('users/$_zipUid/zipPuzzleScore').get();
        final levelSnap =
            await _zipDbRef('users/$_zipUid/zipPuzzleLevel').get();
        score = (scoreSnap.value as int?) ?? 0;
        level = (levelSnap.value as int?) ?? 1;
      } catch (_) {
        final rawScore = await _secureStorage.read(
          key: 'zip_puzzle_total_score',
        );
        final rawLevel = await _secureStorage.read(
          key: 'zip_puzzle_current_level',
        );
        score = int.tryParse(rawScore ?? '') ?? 0;
        level = int.tryParse(rawLevel ?? '') ?? 1;
      }
    } else {
      final rawScore = await _secureStorage.read(key: 'zip_puzzle_total_score');
      final rawLevel = await _secureStorage.read(
        key: 'zip_puzzle_current_level',
      );
      score = int.tryParse(rawScore ?? '') ?? 0;
      level = int.tryParse(rawLevel ?? '') ?? 1;
    }

    if (mounted) {
      setState(() {
        totalScore = score;
        currentLevel = level;
      });
    }
  }

  Future<void> _saveProgress() async {
    if (_zipIsLoggedIn && _zipUid != null) {
      await _zipDbRef('users/$_zipUid/zipPuzzleScore').set(totalScore);
      await _zipDbRef('users/$_zipUid/zipPuzzleLevel').set(currentLevel);
    } else {
      await _secureStorage.write(
        key: 'zip_puzzle_total_score',
        value: totalScore.toString(),
      );
      await _secureStorage.write(
        key: 'zip_puzzle_current_level',
        value: currentLevel.toString(),
      );
    }
  }

  // ── Level Difficulty Calculation ───────────────────────────────────────────

  void _calculateLevelDifficulty() {
    if (currentLevel <= 3) {
      // Fixed easy starting levels — small grid, no barriers
      gridSize = 4;
      pointsForCurrentLevel = 5;
    } else {
      // Truly random difficulty after the tutorial levels
      final rng = Random(DateTime.now().millisecondsSinceEpoch ^ currentLevel);
      gridSize = rng.nextInt(5) + 4; // random: 4, 5, 6, 7, or 8
      switch (gridSize) {
        case 4:  pointsForCurrentLevel = 5;  break;
        case 5:  pointsForCurrentLevel = 10; break;
        case 6:  pointsForCurrentLevel = 20; break;
        case 7:  pointsForCurrentLevel = 30; break;
        default: pointsForCurrentLevel = 40; break;
      }
    }
  }

  String _getDifficultyLabel() {
    if (currentLevel <= 3) return "Tutorial";
    switch (gridSize) {
      case 4:  return "Easy";
      case 5:  return "Medium";
      case 6:  return "Hard";
      case 7:  return "Expert";
      default: return "Master";
    }
  }

  // ── Level Generation (Non-blocking) ────────────────────────────────────────

  void startNewLevel() async {
    _calculateLevelDifficulty();

    setState(() {
      path.clear();
      solution.clear();
      barriers.clear();
      isDrawing = false;
      isLocked = false;
      isLoading = true;
      message = '';
      hintPoint = null;
      _hintCooldownTimer?.cancel();
      hintCooldownSeconds = 0;
      levelStartTime = DateTime.now();
      hintsUsed = 0;
      _overlayController.reset();
    });

    // Force UI update before heavy computation
    await Future.delayed(const Duration(milliseconds: 50));

    try {
      final seed = DateTime.now().millisecondsSinceEpoch + currentLevel;
      final puzzleData = await compute(
        _generatePuzzleTask,
        _GeneratorParams(
          gridSize: gridSize,
          seed: seed,
          avoidPatterns: Set.from(_recentPatterns),
          isEasy: currentLevel <= 3,
        ),
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw TimeoutException('Timeout'),
      );

      if (!mounted) return;

      // Pattern deduplication
      _recentPatterns.add(puzzleData.patternHash);
      if (_recentPatterns.length > maxPatternMemory) {
        _recentPatterns.remove(_recentPatterns.first);
      }

      setState(() {
        waypoints = puzzleData.waypoints;
        barriers = puzzleData.barriers;
        maxVal = puzzleData.maxVal;
        solution = puzzleData.solution;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      _createFallbackPuzzle();
    }
  }

  void _createFallbackPuzzle() {
    final random = Random(DateTime.now().millisecondsSinceEpoch + currentLevel);
    final size = gridSize;

    List<ZipPoint> sol = [];
    bool leftToRight = random.nextBool();

    for (int y = 0; y < size; y++) {
      if (leftToRight) {
        for (int x = 0; x < size; x++) {
          sol.add(ZipPoint(y, x));
        }
      } else {
        for (int x = size - 1; x >= 0; x--) {
          sol.add(ZipPoint(y, x));
        }
      }
      leftToRight = !leftToRight;
    }

    int pathLen = sol.length;
    int numWps = (size * 0.5).round().clamp(3, pathLen);

    Set<int> wpIndices = {0, pathLen - 1};
    while (wpIndices.length < numWps) {
      wpIndices.add(random.nextInt(pathLen));
    }

    Map<ZipPoint, int> waypointMap = {};
    List<int> sorted = wpIndices.toList()..sort();
    for (int i = 0; i < sorted.length; i++) {
      waypointMap[sol[sorted[i]]] = i + 1;
    }

    setState(() {
      waypoints = waypointMap;
      barriers = {};
      solution = sol;
      maxVal = waypointMap.values.reduce((a, b) => a > b ? a : b);
      isLoading = false;
    });
  }

  // ── Puzzle Generator (Isolate) ─────────────────────────────────────────────

  static _PuzzleData _generatePuzzleTask(_GeneratorParams params) {
    final random = Random(params.seed);
    List<ZipPoint> solution = [];
    Set<ZipPoint> visited = {};
    Set<ZipPoint> currentBarriers = {};

    int getUnvisitedNeighborCount(int y, int x, Set<ZipPoint> v, int gSize) {
      int count = 0;
      const dirs = [
        [0, 1],
        [0, -1],
        [1, 0],
        [-1, 0],
      ];
      for (var d in dirs) {
        int ny = y + d[0], nx = x + d[1];
        ZipPoint np = ZipPoint(ny, nx);
        if (ny >= 0 &&
            ny < gSize &&
            nx >= 0 &&
            nx < gSize &&
            !v.contains(np) &&
            !currentBarriers.contains(np)) {
          count++;
        }
      }
      return count;
    }

    int dfsSteps = 0;
    const int maxDfsSteps = 8000;

    bool dfs(int y, int x, int gSize) {
      if (++dfsSteps > maxDfsSteps) return false;
      final p = ZipPoint(y, x);
      solution.add(p);
      visited.add(p);

      final targetLen = gSize * gSize - currentBarriers.length;
      if (solution.length == targetLen) return true;

      const dirs = [
        [0, 1],
        [0, -1],
        [1, 0],
        [-1, 0],
      ];
      List<ZipPoint> neighbors = [];
      for (var d in dirs) {
        int ny = y + d[0], nx = x + d[1];
        ZipPoint np = ZipPoint(ny, nx);
        if (ny >= 0 &&
            ny < gSize &&
            nx >= 0 &&
            nx < gSize &&
            !visited.contains(np) &&
            !currentBarriers.contains(np)) {
          neighbors.add(np);
        }
      }

      neighbors.shuffle(random);
      neighbors.sort(
        (a, b) => getUnvisitedNeighborCount(
          a.y,
          a.x,
          visited,
          gSize,
        ).compareTo(getUnvisitedNeighborCount(b.y, b.x, visited, gSize)),
      );

      for (var np in neighbors) {
        if (dfs(np.y, np.x, gSize)) return true;
      }

      solution.removeLast();
      visited.remove(p);
      return false;
    }

    bool solved = false;
    int currentSize = params.gridSize;
    int totalAttempts = 0;
    const maxTotalAttempts = 20;

    while (!solved && totalAttempts < maxTotalAttempts) {
      totalAttempts++;
      solution.clear();
      visited.clear();
      currentBarriers.clear();
      dfsSteps = 0;

      // Barrier count — easy levels have none; random levels scale with grid
      int numBarriers = 0;
      if (!params.isEasy) {
        if (currentSize == 4) {
          numBarriers = random.nextInt(2);
        } else if (currentSize == 5) {
          numBarriers = random.nextInt(2) + 1;
        } else if (currentSize == 6) {
          numBarriers = random.nextInt(3) + 2;
        } else if (currentSize == 7) {
          numBarriers = random.nextInt(3) + 3;
        } else if (currentSize >= 8) {
          numBarriers = random.nextInt(4) + 4;
        }
      }

      while (currentBarriers.length < numBarriers) {
        currentBarriers.add(
          ZipPoint(random.nextInt(currentSize), random.nextInt(currentSize)),
        );
      }

      ZipPoint startPoint;
      do {
        startPoint = ZipPoint(
          random.nextInt(currentSize),
          random.nextInt(currentSize),
        );
      } while (currentBarriers.contains(startPoint));

      solved = dfs(startPoint.y, startPoint.x, currentSize);
    }

    // Fallback
    if (!solved) {
      solution.clear();
      currentBarriers.clear();
      bool ltr = random.nextBool();
      for (int y = 0; y < currentSize; y++) {
        if (ltr) {
          for (int x = 0; x < currentSize; x++) {
            solution.add(ZipPoint(y, x));
          }
        } else {
          for (int x = currentSize - 1; x >= 0; x--) {
            solution.add(ZipPoint(y, x));
          }
        }
        ltr = !ltr;
      }
    }

    // Waypoint placement
    // Easy levels get maximum waypoints so the path is fully guided;
    // random levels get the normal scaled count.
    int pathLen = solution.length;
    int numWps;
    if (params.isEasy) {
      // Place a waypoint every 2 steps so the path is very obvious
      numWps = (pathLen / 2).ceil().clamp(3, pathLen);
    } else if (currentSize <= 4) {
      numWps = random.nextInt(2) + 3;
    } else if (currentSize == 5) {
      numWps = random.nextInt(3) + 4;
    } else if (currentSize == 6) {
      numWps = random.nextInt(4) + 6;
    } else if (currentSize == 7) {
      numWps = random.nextInt(4) + 8;
    } else {
      numWps = random.nextInt(5) + 10;
    }
    numWps = numWps.clamp(2, pathLen);

    Set<int> wpIndices = {0, pathLen - 1};
    int waypointsToPlace = numWps - 2;
    if (waypointsToPlace > 0) {
      double step = (pathLen - 2) / (waypointsToPlace + 1);
      for (int i = 1; i <= waypointsToPlace; i++) {
        int jitter = random.nextInt(5) - 2;
        int targetIdx = (step * i).round() + jitter;
        targetIdx = targetIdx.clamp(1, pathLen - 2);
        int safety = 0;
        while (wpIndices.contains(targetIdx) && safety < 100) {
          targetIdx = random.nextInt(pathLen - 2) + 1;
          safety++;
        }
        wpIndices.add(targetIdx);
      }
    }

    Map<ZipPoint, int> waypointMap = {};
    List<int> sorted = wpIndices.toList()..sort();
    for (int i = 0; i < sorted.length; i++) {
      waypointMap[solution[sorted[i]]] = i + 1;
    }

    int mVal = waypointMap.values.reduce((a, b) => a > b ? a : b);

    // Pattern hash for deduplication
    String patternHash = _computePatternHash(waypointMap, currentBarriers);

    // Retry if pattern already seen
    if (params.avoidPatterns.contains(patternHash) && totalAttempts < 5) {
      return _generatePuzzleTask(
        _GeneratorParams(
          gridSize: params.gridSize,
          seed: params.seed + totalAttempts * 1000,
          avoidPatterns: params.avoidPatterns,
          isEasy: params.isEasy,
        ),
      );
    }

    return _PuzzleData(
      waypoints: waypointMap,
      barriers: currentBarriers,
      maxVal: mVal,
      gridSize: currentSize,
      solution: solution,
      patternHash: patternHash,
    );
  }

  static String _computePatternHash(
    Map<ZipPoint, int> waypoints,
    Set<ZipPoint> barriers,
  ) {
    List<String> wpList =
        waypoints.entries
            .map((e) => '${e.key.y},${e.key.x}:${e.value}')
            .toList()
          ..sort();
    List<String> barrierList =
        barriers.map((b) => '${b.y},${b.x}').toList()..sort();
    return '${wpList.join('|')}#${barrierList.join('|')}';
  }

  // ── Game Logic ─────────────────────────────────────────────────────────────

  void restartLevel() {
    setState(() {
      path.clear();
      isDrawing = false;
      message = '';
      hintPoint = null;
    });
  }

  void handleStart(int y, int x) {
    if (isLocked) return;
    final pt = ZipPoint(y, x);
    if (barriers.contains(pt)) return;
    int idx = path.indexOf(pt);

    setState(() {
      if (idx != -1) {
        path = path.sublist(0, idx + 1);
      } else if (waypoints[pt] == 1) {
        path = [pt];
        HapticFeedback.lightImpact();
      }
      isDrawing = true;
      message = '';
      hintPoint = null;
      hintRotation = 0;
    });
  }

  void handleMove(int y, int x) {
    if (!isDrawing || isLocked || path.isEmpty) return;

    ZipPoint last = path.last;
    if (last.x == x && last.y == y) return;

    final pt = ZipPoint(y, x);
    if (barriers.contains(pt)) return;
    int idx = path.indexOf(pt);

    if (idx != -1) {
      if (idx == path.length - 2) {
        setState(() => path.removeLast());
        HapticFeedback.selectionClick();
      }
      return;
    }

    bool isAdj = (last.y - y).abs() + (last.x - x).abs() == 1;
    if (isAdj) {
      int? val = waypoints[pt];
      if (val != null && val != getNextWaypointTarget()) return;

      setState(() {
        path.add(pt);
        if (waypoints.containsKey(pt)) {
          HapticFeedback.mediumImpact();
        } else {
          HapticFeedback.selectionClick();
        }
      });
      checkWin(y, x);

      if (val == maxVal) {
        setState(() => isDrawing = false);
      }
    }
  }

  int getNextWaypointTarget() {
    int lastHit = 0;
    for (var p in path) {
      if (waypoints.containsKey(p)) {
        lastHit = max(lastHit, waypoints[p]!);
      }
    }
    return lastHit + 1;
  }

  void checkWin(int y, int x) {
    if (waypoints[ZipPoint(y, x)] == maxVal) {
      if (path.length == gridSize * gridSize - barriers.length) {
        setState(() {
          timeTaken = DateTime.now().difference(
            levelStartTime ?? DateTime.now(),
          );
          totalScore += pointsForCurrentLevel;
          currentLevel++;
          isLocked = true;
          isDrawing = false;
        });
        _saveProgress();
        HapticFeedback.heavyImpact();
        _overlayController.forward();
      } else {
        setState(() {
          message = 'Fill all empty cells.';
          messageColor = AppTheme.primaryBlue;
        });
      }
    }
  }

  // ── HINT SYSTEM ────────────────────────────────────────────────────────────

  void provideHint() async {
    if (isLocked || isLoading || hintCooldownSeconds > 0) return;

    if (solution.isNotEmpty) {
      hintsUsed++;
      _startHintCooldown();

      if (path.isEmpty) {
        setState(() {
          hintPoint = solution[0];
          hintRotation = double.infinity;
          message = 'Start here!';
          messageColor = Colors.orange;
        });
        return;
      }

      int matchLen = 0;
      for (int i = 0; i < path.length && i < solution.length; i++) {
        if (path[i] == solution[i]) {
          matchLen = i + 1;
        } else {
          break;
        }
      }

      if (matchLen == path.length && matchLen < solution.length) {
        setState(() {
          message = '';
          _showArrow(solution[matchLen], from: solution[matchLen - 1]);
        });
        return;
      }

      if (matchLen < path.length) {
        setState(() {
          path = path.sublist(0, matchLen);
          isDrawing = false;

          if (matchLen < solution.length) {
            final ZipPoint from =
                matchLen > 0 ? solution[matchLen - 1] : solution[0];
            _showArrow(solution[matchLen], from: from);
            message = 'Path corrected — follow the arrow.';
            messageColor = Colors.orange;
          } else {
            message = 'You\'re on track!';
            messageColor = Colors.green;
          }
        });
        HapticFeedback.mediumImpact();
        return;
      }

      setState(() {
        message = 'You\'re on track!';
        messageColor = Colors.green;
      });
      return;
    }

    // Fallback solver
    hintsUsed++;
    _startHintCooldown();
    setState(() {
      message = 'Thinking…';
      messageColor = AppTheme.textSecondary;
    });

    List<ZipPoint> solverSeed;
    if (path.isEmpty) {
      ZipPoint? wp1;
      for (final entry in waypoints.entries) {
        if (entry.value == 1) {
          wp1 = entry.key;
          break;
        }
      }
      if (wp1 == null) {
        setState(() => message = '');
        return;
      }
      solverSeed = [wp1];
    } else {
      solverSeed = List<ZipPoint>.from(path);
    }

    try {
      List<ZipPoint>? result = await compute(
        _solveTask,
        _SolverParams(
          currentPath: solverSeed,
          waypoints: waypoints,
          barriers: barriers,
          maxVal: maxVal,
          gridSize: gridSize,
        ),
      ).timeout(const Duration(seconds: 3), onTimeout: () => null);

      if (!mounted) return;

      if (result != null && result.length > solverSeed.length) {
        setState(() {
          message = '';
          _showArrow(result[solverSeed.length], from: solverSeed.last);
        });
      } else {
        setState(() {
          message = 'Try going back a few steps.';
          messageColor = Colors.orange;
        });
      }
    } catch (_) {
      if (mounted) setState(() => message = '');
    }
  }

  void _startHintCooldown() {
    setState(() => hintCooldownSeconds = 5);
    _hintCooldownTimer?.cancel();
    _hintCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        hintCooldownSeconds--;
        if (hintCooldownSeconds <= 0) timer.cancel();
      });
    });
  }

  static List<ZipPoint>? _solveTask(_SolverParams params) {
    Set<ZipPoint> visited = params.currentPath.toSet();
    List<ZipPoint> fullPath = List.from(params.currentPath);

    int getNextWp(List<ZipPoint> pArray) {
      int m = 0;
      for (var p in pArray) {
        if (params.waypoints.containsKey(p)) m = max(m, params.waypoints[p]!);
      }
      return m + 1;
    }

    int steps = 0;
    const int maxSteps = 30000;

    bool solve(int y, int x) {
      if (++steps > maxSteps) return false;

      if (fullPath.length ==
          params.gridSize * params.gridSize - params.barriers.length) {
        return params.waypoints[fullPath.last] == params.maxVal;
      }

      const dirs = [
        [0, 1],
        [0, -1],
        [1, 0],
        [-1, 0],
      ];
      for (var d in dirs) {
        int ny = y + d[0], nx = x + d[1];
        ZipPoint np = ZipPoint(ny, nx);

        if (ny >= 0 &&
            ny < params.gridSize &&
            nx >= 0 &&
            nx < params.gridSize &&
            !visited.contains(np) &&
            !params.barriers.contains(np)) {
          if (params.waypoints[np] != null &&
              params.waypoints[np] != getNextWp(fullPath)) {
            continue;
          }

          fullPath.add(np);
          visited.add(np);
          if (solve(ny, nx)) return true;
          visited.remove(np);
          fullPath.removeLast();
        }
      }
      return false;
    }

    if (params.currentPath.isEmpty) return null;
    return solve(params.currentPath.last.y, params.currentPath.last.x)
        ? fullPath
        : null;
  }

  void _showArrow(ZipPoint step, {ZipPoint? from}) {
    hintPoint = step;

    if (from == null) {
      hintRotation = 0;
      return;
    }
    if (step.y < from.y) {
      hintRotation = 0;
    } else if (step.y > from.y) {
      hintRotation = pi;
    } else if (step.x < from.x) {
      hintRotation = -pi / 2;
    } else if (step.x > from.x) {
      hintRotation = pi / 2;
    } else {
      hintRotation = 0;
    }
  }

  ZipPoint getCellFromLocalPosition(Offset localPosition, double totalWidth) {
    double gap = 8.0;
    double cellSize = (totalWidth - (gridSize - 1) * gap) / gridSize;
    double stepSize = cellSize + gap;
    int x = (localPosition.dx / stepSize).floor();
    int y = (localPosition.dy / stepSize).floor();
    return ZipPoint(y, x);
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          Column(
            children: [
              PremiumHeader(
                title: "Zip Puzzle",
                actions: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Ionicons.star,
                          color: AppTheme.primaryBlue,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "$totalScore",
                          style: const TextStyle(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Level $currentLevel  •  ${_getDifficultyLabel()}  •  ${gridSize}x$gridSize',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textSecondary.withValues(
                                    alpha: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.04,
                                        ),
                                        blurRadius: 30,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child:
                                      isLoading
                                          ? SizedBox(
                                            width: 300,
                                            height: 300,
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                const CircularProgressIndicator(
                                                  strokeWidth: 3,
                                                  color: AppTheme.primaryBlue,
                                                ),
                                                const SizedBox(height: 20),
                                                Text(
                                                  "Generating Level $currentLevel...",
                                                  style: AppTheme.body16
                                                      .copyWith(fontSize: 14),
                                                ),
                                              ],
                                            ),
                                          )
                                          : LayoutBuilder(
                                            builder: (context, constraints) {
                                              double availableWidth =
                                                  constraints.maxWidth;
                                              double gameSize = availableWidth
                                                  .clamp(200.0, 360.0);
                                              double gap = 8;
                                              double cellSize =
                                                  (gameSize -
                                                      (gridSize - 1) * gap) /
                                                  gridSize;

                                              return GestureDetector(
                                                onPanStart: (details) {
                                                  ZipPoint p =
                                                      getCellFromLocalPosition(
                                                        details.localPosition,
                                                        gameSize,
                                                      );
                                                  if (p.x >= 0 &&
                                                      p.x < gridSize &&
                                                      p.y >= 0 &&
                                                      p.y < gridSize) {
                                                    handleStart(p.y, p.x);
                                                  }
                                                },
                                                onPanUpdate: (details) {
                                                  ZipPoint p =
                                                      getCellFromLocalPosition(
                                                        details.localPosition,
                                                        gameSize,
                                                      );
                                                  if (p.x >= 0 &&
                                                      p.x < gridSize &&
                                                      p.y >= 0 &&
                                                      p.y < gridSize) {
                                                    handleMove(p.y, p.x);
                                                  }
                                                },
                                                onPanEnd:
                                                    (_) => setState(
                                                      () => isDrawing = false,
                                                    ),
                                                child: Container(
                                                  width: gameSize,
                                                  height: gameSize,
                                                  color: Colors.transparent,
                                                  child: Stack(
                                                    clipBehavior: Clip.none,
                                                    children: [
                                                      for (
                                                        int y = 0;
                                                        y < gridSize;
                                                        y++
                                                      )
                                                        for (
                                                          int x = 0;
                                                          x < gridSize;
                                                          x++
                                                        )
                                                          Builder(
                                                            builder: (context) {
                                                              ZipPoint pt =
                                                                  ZipPoint(
                                                                    y,
                                                                    x,
                                                                  );
                                                              bool
                                                              isWp = waypoints
                                                                  .containsKey(
                                                                    pt,
                                                                  );
                                                              bool isConnected =
                                                                  path.contains(
                                                                    pt,
                                                                  );
                                                              bool isBarrier =
                                                                  barriers
                                                                      .contains(
                                                                        pt,
                                                                      );

                                                              return Positioned(
                                                                left:
                                                                    x *
                                                                    (cellSize +
                                                                        gap),
                                                                top:
                                                                    y *
                                                                    (cellSize +
                                                                        gap),
                                                                width: cellSize,
                                                                height:
                                                                    cellSize,
                                                                child: AnimatedContainer(
                                                                  duration:
                                                                      const Duration(
                                                                        milliseconds:
                                                                            200,
                                                                      ),
                                                                  decoration: BoxDecoration(
                                                                    color:
                                                                        isBarrier
                                                                            ? AppTheme.textSecondary.withValues(
                                                                              alpha:
                                                                                  0.1,
                                                                            )
                                                                            : isWp
                                                                            ? (isConnected
                                                                                ? AppTheme.primaryBlue.withValues(
                                                                                  alpha:
                                                                                      0.12,
                                                                                )
                                                                                : AppTheme.primaryBlue)
                                                                            : (isConnected
                                                                                ? AppTheme.primaryBlue.withValues(
                                                                                  alpha:
                                                                                      0.08,
                                                                                )
                                                                                : Colors.white),
                                                                    border: Border.all(
                                                                      color:
                                                                          isBarrier
                                                                              ? Colors.transparent
                                                                              : isWp
                                                                              ? AppTheme.primaryBlue
                                                                              : (isConnected
                                                                                  ? AppTheme.primaryBlue.withValues(
                                                                                    alpha:
                                                                                        0.3,
                                                                                  )
                                                                                  : AppTheme.borderGrey),
                                                                      width:
                                                                          isBarrier
                                                                              ? 0
                                                                              : isWp
                                                                              ? (isConnected
                                                                                  ? 4
                                                                                  : 2)
                                                                              : 1.5,
                                                                    ),
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                          cellSize *
                                                                              0.25,
                                                                        ),
                                                                  ),
                                                                  alignment:
                                                                      Alignment
                                                                          .center,
                                                                  child:
                                                                      isBarrier
                                                                          ? Icon(
                                                                            Icons.close_rounded,
                                                                            color: AppTheme.textSecondary.withValues(
                                                                              alpha:
                                                                                  0.3,
                                                                            ),
                                                                            size:
                                                                                cellSize *
                                                                                0.4,
                                                                          )
                                                                          : isWp
                                                                          ? Text(
                                                                            '${waypoints[pt]}',
                                                                            style: TextStyle(
                                                                              fontSize:
                                                                                  cellSize *
                                                                                  0.45,
                                                                              fontWeight:
                                                                                  FontWeight.w600,
                                                                              color:
                                                                                  isConnected
                                                                                      ? AppTheme.primaryBlue
                                                                                      : Colors.white,
                                                                            ),
                                                                          )
                                                                          : null,
                                                                ),
                                                              );
                                                            },
                                                          ),
                                                      IgnorePointer(
                                                        child: CustomPaint(
                                                          size: Size(
                                                            gameSize,
                                                            gameSize,
                                                          ),
                                                          painter: PathPainter(
                                                            path: path,
                                                            cellSize: cellSize,
                                                            gap: gap,
                                                            pathColor:
                                                                AppTheme
                                                                    .primaryBlue,
                                                          ),
                                                        ),
                                                      ),
                                                      if (hintPoint != null)
                                                        Positioned(
                                                          left:
                                                              hintPoint!.x *
                                                                  (cellSize +
                                                                      gap) +
                                                              cellSize / 2 -
                                                              15,
                                                          top:
                                                              hintPoint!.y *
                                                                  (cellSize +
                                                                      gap) +
                                                              cellSize / 2 -
                                                              15,
                                                          child: AnimatedBuilder(
                                                            animation:
                                                                _bounceAnimation,
                                                            builder: (
                                                              context,
                                                              child,
                                                            ) {
                                                              if (hintRotation ==
                                                                  double
                                                                      .infinity) {
                                                                final double
                                                                scale =
                                                                    1.0 +
                                                                    (_bounceAnimation.value +
                                                                            5) /
                                                                        50.0;
                                                                return Transform.scale(
                                                                  scale: scale,
                                                                  child: Container(
                                                                    width: 30,
                                                                    height: 30,
                                                                    decoration: BoxDecoration(
                                                                      color: Colors
                                                                          .orangeAccent
                                                                          .withValues(
                                                                            alpha:
                                                                                0.35,
                                                                          ),
                                                                      shape:
                                                                          BoxShape
                                                                              .circle,
                                                                      border: Border.all(
                                                                        color:
                                                                            Colors.orangeAccent,
                                                                        width:
                                                                            2,
                                                                      ),
                                                                    ),
                                                                    child: const Icon(
                                                                      Icons
                                                                          .touch_app_rounded,
                                                                      color:
                                                                          Colors
                                                                              .orangeAccent,
                                                                      size: 16,
                                                                    ),
                                                                  ),
                                                                );
                                                              }

                                                              return Transform.translate(
                                                                offset: Offset(
                                                                  sin(
                                                                        hintRotation,
                                                                      ) *
                                                                      _bounceAnimation
                                                                          .value,
                                                                  -cos(
                                                                        hintRotation,
                                                                      ) *
                                                                      _bounceAnimation
                                                                          .value,
                                                                ),
                                                                child: Transform.rotate(
                                                                  angle:
                                                                      hintRotation,
                                                                  child: Container(
                                                                    width: 30,
                                                                    height: 30,
                                                                    decoration: BoxDecoration(
                                                                      color: Colors
                                                                          .orangeAccent
                                                                          .withValues(
                                                                            alpha:
                                                                                0.25,
                                                                          ),
                                                                      shape:
                                                                          BoxShape
                                                                              .circle,
                                                                    ),
                                                                    child: const Icon(
                                                                      Icons
                                                                          .arrow_upward_rounded,
                                                                      color:
                                                                          Colors
                                                                              .orangeAccent,
                                                                      size: 22,
                                                                    ),
                                                                  ),
                                                                ),
                                                              );
                                                            },
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                ),
                              ),
                              const SizedBox(height: 32),
                              SizedBox(
                                height: 50,
                                child: Text(
                                  message,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                    color: messageColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                child: Text(
                                  "Connect all numbers in sequence and fill all empty boxes. Navigate around the dark barrier blocks.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.5,
                                    color: AppTheme.textSecondary.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _GameButton(
                                    text: 'Restart',
                                    icon: Ionicons.refresh,
                                    color: AppTheme.textPrimary,
                                    onTap: restartLevel,
                                  ),
                                  const SizedBox(width: 16),
                                  _HintButton(
                                    text:
                                        hintCooldownSeconds > 0
                                            ? '$hintCooldownSeconds'
                                            : 'Hint',
                                    icon:
                                        hintCooldownSeconds > 0
                                            ? Ionicons.time_outline
                                            : Ionicons.bulb_outline,
                                    color:
                                        hintCooldownSeconds > 0
                                            ? Colors.grey
                                            : Colors.orange,
                                    onTap: provideHint,
                                    isCooldown: hintCooldownSeconds > 0,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 80),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          _GameResultOverlay(
            level: currentLevel - 1,
            points: pointsForCurrentLevel,
            totalScore: totalScore,
            timeTaken: timeTaken,
            hintsUsed: hintsUsed,
            animation: _overlayController,
            onContinue: startNewLevel,
            onClose: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

// ── PathPainter ──────────────────────────────────────────────────────────────

class PathPainter extends CustomPainter {
  final List<ZipPoint> path;
  final double cellSize;
  final double gap;
  final Color pathColor;

  PathPainter({
    required this.path,
    required this.cellSize,
    required this.gap,
    required this.pathColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (path.length < 2) return;

    final paint =
        Paint()
          ..color = pathColor.withValues(alpha: 0.5)
          ..strokeWidth = cellSize * 0.35
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke;

    final flutterPath = Path();
    Offset getCenter(ZipPoint p) => Offset(
      p.x * (cellSize + gap) + cellSize / 2,
      p.y * (cellSize + gap) + cellSize / 2,
    );

    flutterPath.moveTo(getCenter(path[0]).dx, getCenter(path[0]).dy);
    for (int i = 1; i < path.length; i++) {
      flutterPath.lineTo(getCenter(path[i]).dx, getCenter(path[i]).dy);
    }
    canvas.drawPath(flutterPath, paint);
  }

  @override
  bool shouldRepaint(covariant PathPainter oldDelegate) => true;
}

// ── UI Widgets ───────────────────────────────────────────────────────────────

class _GameButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _GameButton({
    required this.text,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: color.withValues(alpha: 0.2)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                text,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HintButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool isCooldown;

  const _HintButton({
    required this.text,
    required this.icon,
    required this.color,
    required this.onTap,
    this.isCooldown = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color:
          isCooldown ? Colors.grey.withValues(alpha: 0.1) : Colors.transparent,
      child: InkWell(
        onTap:
            isCooldown
                ? null
                : () {
                  HapticFeedback.lightImpact();
                  onTap();
                },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: color.withValues(alpha: 0.2)),
            borderRadius: BorderRadius.circular(16),
            color: isCooldown ? Colors.grey.withValues(alpha: 0.05) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                text,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Result Overlay ───────────────────────────────────────────────────────────

class _GameResultOverlay extends StatelessWidget {
  final int level;
  final int points;
  final int totalScore;
  final Duration? timeTaken;
  final int hintsUsed;
  final Animation<double> animation;
  final VoidCallback onContinue;
  final VoidCallback onClose;

  const _GameResultOverlay({
    required this.level,
    required this.points,
    required this.totalScore,
    this.timeTaken,
    this.hintsUsed = 0,
    required this.animation,
    required this.onContinue,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return FadeTransition(
          opacity: animation,
          child: IgnorePointer(ignoring: animation.value < 0.8, child: child),
        );
      },
      child: Container(
        color: Colors.black.withValues(alpha: 0.6),
        width: double.infinity,
        height: double.infinity,
        child: Center(
          child: ScaleTransition(
            scale: CurvedAnimation(parent: animation, curve: Curves.elasticOut),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryBlue.withValues(alpha: 0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: -12,
                    right: -12,
                    child: GestureDetector(
                      onTap: onClose,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Ionicons.trophy_outline,
                          size: 60,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        "Level $level Complete!",
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                          letterSpacing: -1.0,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "+$points Points",
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          color: Colors.orange,
                        ),
                      ),
                      Text(
                        "Total: $totalScore",
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (timeTaken != null)
                        Text(
                          "Time: ${timeTaken!.inSeconds}s   •   Hints: $hintsUsed",
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.textSecondary.withValues(
                              alpha: 0.8,
                            ),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: onContinue,
                          child: const Text("Next Level"),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
