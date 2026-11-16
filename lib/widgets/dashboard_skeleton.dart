import 'package:flutter/material.dart';

class DashboardSkeleton extends StatefulWidget {
  const DashboardSkeleton({super.key});

  @override
  State<DashboardSkeleton> createState() => _DashboardSkeletonState();
}

class _DashboardSkeletonState extends State<DashboardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer;

  @override
  void initState() {
    super.initState();
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, child) {
        final slide = (_shimmer.value * 2) - 1;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(slide - 1.2, 0),
              end: Alignment(slide + 1.2, 0),
              colors: const [
                Color(0xFFE3EEE6),
                Color(0xFFF8FBF8),
                Color(0xFFE3EEE6),
              ],
              stops: const [0.25, 0.5, 0.75],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          _HeaderBone(),
          SizedBox(height: 22),
          _Bone(width: 160, height: 18),
          SizedBox(height: 8),
          _Bone(width: 120, height: 12),
          SizedBox(height: 14),
          _MetricGrid(),
          SizedBox(height: 26),
          _Bone(width: 140, height: 18),
          SizedBox(height: 14),
          _ActionGrid(),
        ],
      ),
    );
  }
}

class _HeaderBone extends StatelessWidget {
  const _HeaderBone();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 168,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2E7D32),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Bone(width: 110, height: 12, color: Color(0x66FFFFFF)),
          SizedBox(height: 12),
          _Bone(width: 180, height: 24, color: Color(0x99FFFFFF)),
          SizedBox(height: 10),
          _Bone(width: 140, height: 12, color: Color(0x66FFFFFF)),
          Spacer(),
          _Bone(height: 42, color: Color(0x33FFFFFF), radius: 13),
        ],
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.18,
      children: const [_CardBone(), _CardBone(), _CardBone(), _CardBone()],
    );
  }
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 0.78,
      children: List.generate(6, (_) => const _CardBone(radius: 17)),
    );
  }
}

class _CardBone extends StatelessWidget {
  const _CardBone({this.radius = 18});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFFE6EDE7)),
      ),
      child: const Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Bone(width: 36, height: 36, radius: 12),
            Spacer(),
            _Bone(width: 72, height: 16),
            SizedBox(height: 8),
            _Bone(width: 54, height: 10),
          ],
        ),
      ),
    );
  }
}

class _Bone extends StatelessWidget {
  const _Bone({
    this.width,
    this.height = 14,
    this.radius = 8,
    this.color = const Color(0xFFE6EDE7),
  });

  final double? width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
