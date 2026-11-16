import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../core/attendance_format.dart';
import '../core/theme.dart';
import '../pages/attendance_page.dart';
import '../providers/attendance_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../services/device_location.dart';

class HomePunchBar extends StatefulWidget {
  const HomePunchBar({super.key});

  @override
  State<HomePunchBar> createState() => _HomePunchBarState();
}

class _HomePunchBarState extends State<HomePunchBar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refresh();
      warmLocation();
    });
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    await context.read<AttendanceProvider>().refresh(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
  }

  Future<void> _punch(bool punchOut) async {
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) {
      _show('Please log in again.');
      return;
    }

    final attendance = context.read<AttendanceProvider>();
    context.read<DashboardProvider>().invalidateInFlight();
    final result = punchOut
        ? await attendance.checkOut(
            token: token,
            tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
          )
        : await attendance.checkIn(
            token: token,
            tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
          );
    if (!mounted) return;
    _show(result.message, prompt: result.prompt);
    final currentToken = auth.token;
    if (currentToken != null) {
      await context.read<DashboardProvider>().refresh(
        token: currentToken,
        tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
      );
    }
    if (!mounted) return;
    if (!result.success && attendance.today == null) {
      await _refresh();
    }
  }

  void _show(String message, {LocationPrompt prompt = LocationPrompt.none}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        action: prompt == LocationPrompt.none
            ? null
            : SnackBarAction(
                label: 'Settings',
                textColor: Colors.white,
                onPressed: () {
                  if (prompt == LocationPrompt.appSettings) {
                    Geolocator.openAppSettings();
                  } else {
                    Geolocator.openLocationSettings();
                  }
                },
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final snapshot = attendance.today;
    final punchedOut = snapshot?.isPunchedOut ?? false;
    final punchedIn = snapshot?.isPunchedIn ?? false;
    final record = snapshot?.record;

    return Material(
      color: Colors.white,
      elevation: 10,
      shadowColor: const Color(0x14000000),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (punchedOut)
              _CompletedCard(
                outTime: formatClock(record?.checkOut?.displayTime),
                worked: formatWorkedMinutes(record?.workedMinutes),
                onView: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AttendancePage()),
                  );
                },
              )
            else ...[
              // if (punchedIn)
              //   Padding(
              //     padding: const EdgeInsets.only(bottom: 8),
              //     child: Text(
              //       'Punched in at ${formatClock(record?.checkIn?.displayTime)}',
              //       textAlign: TextAlign.center,
              //       style: const TextStyle(
              //         color: AppColors.darkGreen,
              //         fontWeight: FontWeight.w700,
              //         fontSize: 12,
              //       ),
              //     ),
              //   ),
              PunchSlider(
                label: punchedIn ? 'Swipe to Punch Out' : 'Swipe to Punch In',
                color: punchedIn ? const Color(0xFFC62828) : AppColors.primary,
                busy:
                    attendance.punching ||
                    (attendance.loading && attendance.today == null),
                onConfirmed: () => _punch(punchedIn),
              ),
              // const SizedBox(height: 6),
              // const Text(
              //   'Current location is sent with your punch',
              //   textAlign: TextAlign.center,
              //   style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              // ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompletedCard extends StatelessWidget {
  const _CompletedCard({
    required this.outTime,
    required this.worked,
    required this.onView,
  });

  final String outTime;
  final String worked;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_rounded, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Day completed',
                  style: TextStyle(
                    color: AppColors.darkGreen,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Clocked out at $outTime · $worked',
                  style: const TextStyle(
                    color: Color(0xFF52735A),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onView, child: const Text('View')),
        ],
      ),
    );
  }
}

class PunchSlider extends StatefulWidget {
  const PunchSlider({
    super.key,
    required this.label,
    required this.color,
    required this.onConfirmed,
    this.busy = false,
  });

  final String label;
  final Color color;
  final Future<void> Function() onConfirmed;
  final bool busy;

  @override
  State<PunchSlider> createState() => _PunchSliderState();
}

class _PunchSliderState extends State<PunchSlider>
    with SingleTickerProviderStateMixin {
  late final AnimationController _snap;
  double _drag = 0;
  double _from = 0;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _snap =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 220),
        )..addListener(() {
          final t = Curves.easeOut.transform(_snap.value);
          setState(() => _drag = _from * (1 - t));
        });
  }

  @override
  void didUpdateWidget(PunchSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.label != widget.label) {
      _locked = false;
      _drag = 0;
    }
  }

  @override
  void dispose() {
    _snap.dispose();
    super.dispose();
  }

  void _release(double max) {
    if (_drag >= max * 0.82) {
      setState(() {
        _drag = max;
        _locked = true;
      });
      HapticFeedback.mediumImpact();
      widget.onConfirmed().whenComplete(() {
        if (!mounted) return;
        setState(() => _locked = false);
        _animateToZero();
      });
      return;
    }
    _animateToZero();
  }

  void _animateToZero() {
    _from = _drag;
    _snap.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final blocked = widget.busy || _locked;
    return Semantics(
      button: true,
      label: widget.label,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const thumb = 46.0;
          const inset = 6.0;
          final max = (constraints.maxWidth - thumb - inset * 2).clamp(
            0.0,
            10000.0,
          );
          final progress = max == 0 ? 0.0 : (_drag / max).clamp(0.0, 1.0);

          return GestureDetector(
            onHorizontalDragUpdate: blocked
                ? null
                : (details) {
                    _snap.stop();
                    setState(() {
                      _drag = (_drag + details.delta.dx).clamp(0.0, max);
                    });
                  },
            onHorizontalDragEnd: blocked ? null : (_) => _release(max),
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                color: Color.lerp(
                  widget.color.withValues(alpha: 0.12),
                  widget.color.withValues(alpha: 0.22),
                  progress,
                ),
                borderRadius: BorderRadius.circular(40),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 48),
                    child: Opacity(
                      opacity: (1 - progress).clamp(0.0, 1.0),
                      child: Text(
                        blocked ? 'Please wait...' : widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.color,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: inset + _drag,
                    child: Container(
                      
                      width: thumb,
                      height: thumb,
                      decoration: BoxDecoration(
                        color: widget.color,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: widget.color.withValues(alpha: 0.28),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: blocked
                          ? const Padding(
                              padding: EdgeInsets.all(15),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 20
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
