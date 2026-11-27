import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/responsive.dart';
import '../core/attendance_format.dart';
import '../core/theme.dart';
import '../models/attendance_record.dart';
import '../providers/attendance_provider.dart';
import '../providers/auth_provider.dart';
import '../services/place_name.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    await context.read<AttendanceProvider>().refresh(
      token: token,
      tokenType: auth.loginResponse?.tokenType ?? 'Bearer',
    );
  }

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: Column(
        children: [
          if (attendance.loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: centeredPadding(
                  MediaQuery.sizeOf(context).width,
                  maxWidth: Breakpoints.content,
                  top: 16,
                  bottom: 16,
                ),
                children: [
                  _TodayCard(snapshot: attendance.today),
                  if (attendance.summary != null) ...[
                    const SizedBox(height: 16),
                    _SummaryRow(summary: attendance.summary!),
                  ],
                  const SizedBox(height: 22),
                  const Text(
                    'Recent attendance',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Punch in and punch out from the Home slider',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!attendance.loading && attendance.history.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No attendance records yet.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    ...attendance.history.map(
                      (record) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _HistoryTile(record: record),
                      ),
                    ),
                  if (attendance.errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      attendance.errorMessage!,
                      style: const TextStyle(color: Color(0xFFC62828)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.snapshot});

  final AttendanceSnapshot? snapshot;

  @override
  Widget build(BuildContext context) {
    final record = snapshot?.record;
    final status = snapshot == null
        ? 'Not marked'
        : snapshot!.isPunchedOut
        ? 'Punched out'
        : snapshot!.isPunchedIn
        ? 'Punched in'
        : punchStatusLabel(snapshot!.status);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6EDE7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Today',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _StatusChip(
                label: status,
                active:
                    snapshot?.isPunchedIn == true ||
                    snapshot?.isPunchedOut == true,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            formatDayLabel(snapshot?.date ?? record?.date),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _TimeBlock(
                  label: 'Punch in',
                  value: formatClock(record?.checkIn?.displayTime),
                ),
              ),
              Expanded(
                child: _TimeBlock(
                  label: 'Punch out',
                  value: formatClock(record?.checkOut?.displayTime),
                ),
              ),
              Expanded(
                child: _TimeBlock(
                  label: 'Worked',
                  value: record?.checkIn != null && record?.checkOut == null
                      ? 'In progress'
                      : formatWorkedMinutes(record?.workedMinutes),
                ),
              ),
            ],
          ),
          if (record?.checkIn != null) ...[
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _LocationLine(title: 'Punch in location', event: record!.checkIn!),
          ],
          if (record?.checkOut != null) ...[
            const SizedBox(height: 10),
            _LocationLine(
              title: 'Punch out location',
              event: record!.checkOut!,
            ),
          ],
          if (record == null)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Swipe to punch in from Home. Your current location is saved with the punch.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeBlock extends StatelessWidget {
  const _TimeBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _LocationLine extends StatefulWidget {
  const _LocationLine({required this.title, required this.event});

  final String title;
  final PunchEvent event;

  @override
  State<_LocationLine> createState() => _LocationLineState();
}

class _LocationLineState extends State<_LocationLine> {
  String? _place;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant _LocationLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.event.latitude != widget.event.latitude ||
        oldWidget.event.longitude != widget.event.longitude) {
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final place = await lookupPlaceName(
      widget.event.latitude,
      widget.event.longitude,
    );
    if (!mounted) return;
    setState(() {
      _place = place;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final details = <String>[
      if (event.accuracyM != null) '±${event.accuracyM!.round()} m',
      if (event.withinGeofence == true) 'Inside area',
      if (event.withinGeofence == false) 'Outside area',
    ];
    final fallback =
        '${formatCoordinate(event.latitude)}, ${formatCoordinate(event.longitude)}';
    final label = _loading
        ? 'Finding location...'
        : (_place == null || _place!.isEmpty ? fallback : _place!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            height: 1.35,
          ),
        ),
        if (details.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              details.join(' · '),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.summary});

  final AttendanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final hours =
        summary.workingHoursLabel ??
        (summary.workingMinutes == null
            ? null
            : formatWorkedMinutes(summary.workingMinutes));

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (summary.present != null)
          _StatChip(
            label: 'Present',
            value: '${summary.present}',
            color: const Color(0xFFE8F5E9),
          ),
        if (summary.absent != null)
          _StatChip(
            label: 'Absent',
            value: '${summary.absent}',
            color: const Color(0xFFFFEBEE),
          ),
        if (summary.lateCount != null)
          _StatChip(
            label: 'Late',
            value: '${summary.lateCount}',
            color: const Color(0xFFFFF8E1),
          ),
        if (summary.halfDays != null)
          _StatChip(
            label: 'Half days',
            value: '${summary.halfDays}',
            color: const Color(0xFFFFF3E0),
          ),
        if (hours != null)
          _StatChip(
            label: 'Working hours',
            value: hours,
            color: const Color(0xFFE3F2FD),
          ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final status = record.checkOut != null
        ? 'Punched out'
        : record.checkIn != null
        ? 'Punched in'
        : punchStatusLabel(record.status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6EDE7)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDayLabel(record.date),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatClock(record.checkIn?.displayTime)} – ${formatClock(record.checkOut?.displayTime)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                status,
                style: TextStyle(
                  color: record.checkOut != null
                      ? AppColors.primary
                      : const Color(0xFFC62828),
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formatWorkedMinutes(record.workedMinutes),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFE8F5E9) : const Color(0xFFF3F5F4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? AppColors.darkGreen : AppColors.textSecondary,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}
