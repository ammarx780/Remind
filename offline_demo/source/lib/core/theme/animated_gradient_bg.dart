import 'package:remind/offline.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class AnimatedGradientBackground extends StatefulWidget {
  final Widget child;
  const AnimatedGradientBackground({super.key, required this.child});

  @override
  State<AnimatedGradientBackground> createState() =>
      _AnimatedGradientBackgroundState();
}

class _AnimatedGradientBackgroundState extends State<AnimatedGradientBackground> {
  // Using Stack + Positioned is significantly more efficient on old 
  // Androids than CustomPaint with RadialGradients because the engine can 
  // cache the layers and only composit them.
  
  double _time = 0.0;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    // Update at a lower frequency (20fps) for older devices to save CPU/GPU cycles.
    // This is barely noticeable for slow-moving background blobs.
    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (mounted) {
        setState(() {
          _time += 0.05;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Cache size to avoid re-querying
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFFF4F7FC)),

        // Optimized Blobs using Stack and DecoratedBox
        
        // Blob 1
        _buildBlob(
          left: w * 0.4 + math.cos(_time * 0.4) * w * 0.2,
          top: h * 0.1 + math.sin(_time * 0.5) * h * 0.1,
          radius: w * 1.2,
          color: const Color(0xFF5B8FD8).withOpacity( 0.12),
        ),

        // Blob 2
        _buildBlob(
          left: w * 0.1 + math.sin(_time * 0.3) * w * 0.1,
          top: h * 0.6 + math.cos(_time * 0.4) * h * 0.1,
          radius: w * 1.4,
          color: const Color(0xFF82B1FF).withOpacity( 0.10),
        ),

        // Blob 3
        _buildBlob(
          left: w * 0.6 + math.cos(_time * 0.5 + 1.5) * w * 0.15,
          top: h * 0.4 + math.sin(_time * 0.3) * h * 0.15,
          radius: w * 1.1,
          color: const Color(0xFFB39DDB).withOpacity( 0.10),
        ),

        widget.child,
      ],
    );
  }

  Widget _buildBlob({
    required double left,
    required double top,
    required double radius,
    required Color color,
  }) {
    return Positioned(
      left: left - radius / 2,
      top: top - radius / 2,
      child: Container(
        width: radius,
        height: radius,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withOpacity( 0.0)],
            stops: const [0.2, 1.0],
          ),
        ),
      ),
    );
  }
}
