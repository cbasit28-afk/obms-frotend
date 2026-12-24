import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../services/supervisor_service.dart';
import 'view_feedback_screen.dart';

// Office Boy Reviews — average rating ke hisaab se ranked list.
// Data: GET /api/Supervisor/officeboy-reviews
class SupervisorReviewScreen extends StatefulWidget {
  const SupervisorReviewScreen({super.key});

  @override
  State<SupervisorReviewScreen> createState() => _SupervisorReviewScreenState();
}

class _SupervisorReviewScreenState extends State<SupervisorReviewScreen> {
  List<dynamic> _rows = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });
      final data = await SupervisorService.getOfficeBoyReviews();
      if (!mounted) return;
      setState(() {
        _rows = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // ── Helpers ────────────────────────────────────────────────
  int _asInt(dynamic value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  double _asDouble(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0.0;

  String _initials(String name) {
    final parts = name
        .trim()
        .split(' ')
        .where((p) => p.trim().isNotEmpty)
        .toList();
    final filtered = parts
        .where(
          (p) =>
              !['dr.', 'prof.', 'mr.', 'ms.', 'mrs.'].contains(p.toLowerCase()),
        )
        .toList();
    final words = filtered.isEmpty ? parts : filtered;
    if (words.isEmpty) return '?';
    if (words.length == 1) return words[0][0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  Color _levelColor(String level) {
    switch (level.toLowerCase()) {
      case 'excellent':
        return AppColors.success;
      case 'good':
        return const Color(0xFF1565C0);
      case 'average':
        return AppColors.warning;
      case 'needs improvement':
        return AppColors.error;
      default:
        return AppColors.textGrey;
    }
  }

  Color _levelBg(String level) {
    switch (level.toLowerCase()) {
      case 'excellent':
        return const Color(0xFFE8F5E9);
      case 'good':
        return const Color(0xFFE3F2FD);
      case 'average':
        return const Color(0xFFFFF3E0);
      case 'needs improvement':
        return const Color(0xFFFFEBEE);
      default:
        return const Color(0xFFF5F5F5);
    }
  }

  Color _rankColor(int? rank) {
    switch (rank) {
      case 1:
        return const Color(0xFFD4A017); // gold
      case 2:
        return const Color(0xFF8E9AAF); // silver
      case 3:
        return const Color(0xFFB06A3B); // bronze
      default:
        return AppColors.textGrey;
    }
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return '';
    }
  }

  // Filled / half / empty stars (average ko nearest half par round karke)
  Widget _buildStars(double rating, {double size = 18}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final remaining = rating - i;
        final icon = remaining >= 0.75
            ? Icons.star_rounded
            : remaining >= 0.25
            ? Icons.star_half_rounded
            : Icons.star_border_rounded;
        return Icon(icon, size: size, color: const Color(0xFFF5A623));
      }),
    );
  }

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F4),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _error != null
                ? _buildError()
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _load,
                    child: _rows.isEmpty
                        ? _buildEmpty()
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
                            children: [
                              _buildSummary(),
                              const SizedBox(height: 14),
                              _buildListLabel(),
                              const SizedBox(height: 10),
                              ...List.generate(
                                _rows.length,
                                (i) => _buildObCard(_rows[i], i),
                              ),
                            ],
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Office Boy Reviews',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Ranked by average faculty rating',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.star_rounded,
              color: Color(0xFFFFD54F),
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  // ── Summary card ───────────────────────────────────────────
  Widget _buildSummary() {
    final ratedObs = _rows.where((r) => _asInt(r['ratedTasks']) > 0).length;
    var totalRated = 0;
    var weightedSum = 0.0;
    for (final row in _rows) {
      final count = _asInt(row['ratedTasks']);
      if (count == 0) continue;
      totalRated += count;
      weightedSum += _asDouble(row['averageRating']) * count;
    }
    final overallAvg = totalRated == 0 ? 0.0 : weightedSum / totalRated;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          _summaryItem(
            value: '$ratedObs/${_rows.length}',
            label: 'Rated OBs',
            icon: Icons.people_alt_outlined,
          ),
          _summaryDivider(),
          _summaryItem(
            value: overallAvg.toStringAsFixed(1),
            label: 'Overall Avg',
            icon: Icons.star_rounded,
            valueColor: const Color(0xFFF5A623),
          ),
          _summaryDivider(),
          _summaryItem(
            value: '$totalRated',
            label: 'Total Reviews',
            icon: Icons.rate_review_outlined,
          ),
        ],
      ),
    );
  }

  Widget _summaryDivider() =>
      Container(width: 1, height: 34, color: AppColors.border);

  Widget _summaryItem({
    required String value,
    required String label,
    required IconData icon,
    Color? valueColor,
  }) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: AppColors.textGrey),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: valueColor ?? AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildListLabel() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Ranked by Average Rating',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ViewFeedbackScreen()),
          ),
          icon: const Icon(Icons.sentiment_dissatisfied_outlined, size: 15),
          label: const Text('Poor Feedback', style: TextStyle(fontSize: 11.5)),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.error,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: const Size(0, 30),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }

  // ── Office boy row/card ────────────────────────────────────
  Widget _buildObCard(dynamic row, int index) {
    final name = row['name'] as String? ?? 'Office Boy';
    final imagePath = row['imagePath'] as String?;
    final floors = (row['floors'] as List<dynamic>? ?? [])
        .where((f) => f != null)
        .cast<String>()
        .toList();
    final floor = floors.isNotEmpty ? floors.join(', ') : 'No floor assigned';
    final rank = row['rank'] is num ? (row['rank'] as num).toInt() : null;
    final rated = _asInt(row['ratedTasks']);
    final total = _asInt(row['totalTasks']);
    final completed = _asInt(row['completedTasks']);
    final avg = _asDouble(row['averageRating']);
    final level = row['performanceLevel'] as String? ?? 'No ratings yet';
    final score = _asInt(row['performanceScore']);
    final levelColor = _levelColor(level);

    return GestureDetector(
      onTap: () => _showReviews(row),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Rank badge
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: rank == null
                    ? const Color(0xFFF0F0F0)
                    : _rankColor(rank),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                rank == null ? '—' : '#$rank',
                style: TextStyle(
                  fontSize: rank == null ? 13 : 12,
                  fontWeight: FontWeight.w800,
                  color: rank == null ? AppColors.textGrey : Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),

            // Avatar
            Container(
              width: 44,
              height: 44,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: (imagePath != null && imagePath.isNotEmpty)
                  ? Image.network(
                      '${AppStrings.baseUrl}$imagePath',
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _initialsAvatar(name),
                    )
                  : _initialsAvatar(name),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _levelBg(level),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          level,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: levelColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$floor · $completed/$total tasks completed',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textGrey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      _buildStars(avg, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        avg.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const Text(
                        ' / 5.0',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textGrey,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          rated == 0
                              ? 'No ratings yet'
                              : '$rated rated task${rated == 1 ? '' : 's'}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textGrey,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Text(
                        rated == 0 ? '—' : 'Score $score%',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: rated == 0 ? AppColors.textGrey : levelColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: avg / 5.0,
                            minHeight: 5,
                            backgroundColor: const Color(0xFFEEEEEE),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              rated == 0 ? AppColors.border : levelColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textGrey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _initialsAvatar(String name) => Center(
    child: Text(
      _initials(name),
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
    ),
  );

  // ── Task-wise reviews bottom sheet ─────────────────────────
  void _showReviews(dynamic row) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (ctx, scrollController) =>
            _buildReviewsSheet(ctx, scrollController, row),
      ),
    );
  }

  Widget _buildReviewsSheet(
    BuildContext ctx,
    ScrollController scrollController,
    dynamic row,
  ) {
    final name = row['name'] as String? ?? 'Office Boy';
    final imagePath = row['imagePath'] as String?;
    final floors = (row['floors'] as List<dynamic>? ?? [])
        .where((f) => f != null)
        .cast<String>()
        .toList();
    final floor = floors.isNotEmpty ? floors.join(', ') : 'No floor assigned';
    final avg = _asDouble(row['averageRating']);
    final level = row['performanceLevel'] as String? ?? 'No ratings yet';
    final levelColor = _levelColor(level);
    final rated = _asInt(row['ratedTasks']);
    final completed = _asInt(row['completedTasks']);
    final total = _asInt(row['totalTasks']);
    final score = _asInt(row['performanceScore']);
    final reviews = (row['reviews'] as List<dynamic>? ?? []);

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF7FAF8),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            width: 42,
            height: 4,
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: (imagePath != null && imagePath.isNotEmpty)
                      ? Image.network(
                          '${AppStrings.baseUrl}$imagePath',
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _initialsAvatar(name),
                        )
                      : _initialsAvatar(name),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        floor,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close_rounded),
                  color: AppColors.textGrey,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildStars(avg, size: 19),
                      const SizedBox(width: 8),
                      Text(
                        avg.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Text(
                        '/ 5.0',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textGrey,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _levelBg(level),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          level,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: levelColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _statPill('$rated', 'Rated'),
                      const SizedBox(width: 8),
                      _statPill('$completed', 'Completed'),
                      const SizedBox(width: 8),
                      _statPill('$total', 'Total tasks'),
                      const SizedBox(width: 8),
                      _statPill('$score%', 'Score'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Text(
                  'Task-wise Reviews',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '(${reviews.length})',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: reviews.isEmpty
                ? _sheetEmpty()
                : ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: reviews.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _buildReviewTile(reviews[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statPill(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7F6),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: const TextStyle(fontSize: 9.5, color: AppColors.textGrey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewTile(dynamic review) {
    final rating = _asInt(review['rating']);
    final remarks = (review['remarks'] as String?)?.trim() ?? '';
    final faculty = review['faculty'] as String? ?? '';
    final location = review['location'] as String? ?? '';
    final description = (review['description'] as String?)?.trim() ?? '';
    final date = _formatDate(review['taskTime'] as String?);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildStars(rating.toDouble(), size: 15),
              const SizedBox(width: 6),
              Text(
                '$rating/5',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const Spacer(),
              if (date.isNotEmpty)
                Text(
                  date,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textGrey,
                  ),
                ),
            ],
          ),
          if (remarks.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              '“$remarks”',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textDark,
                height: 1.3,
              ),
            ),
          ],
          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Task: $description',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textGrey,
                fontStyle: FontStyle.italic,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (faculty.isNotEmpty || location.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 12,
                  color: AppColors.textGrey,
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    faculty,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textGrey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (location.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.place_outlined,
                    size: 12,
                    color: AppColors.textGrey,
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      location,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textGrey,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _sheetEmpty() {
    return ListView(
      children: const [
        SizedBox(height: 40),
        Icon(Icons.rate_review_outlined, size: 44, color: AppColors.border),
        SizedBox(height: 10),
        Center(
          child: Text(
            'No reviews yet',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textGrey,
            ),
          ),
        ),
        SizedBox(height: 4),
        Center(
          child: Text(
            'Faculty ratings will appear here once tasks are reviewed.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.textGrey),
          ),
        ),
      ],
    );
  }

  // ── Error / empty states ───────────────────────────────────
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 56,
              color: AppColors.textGrey,
            ),
            const SizedBox(height: 14),
            Text(
              _error ?? 'Something went wrong',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _load,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return ListView(
      children: const [
        SizedBox(height: 120),
        Icon(Icons.people_outline_rounded, size: 60, color: AppColors.border),
        SizedBox(height: 12),
        Center(
          child: Text(
            'No office boys found',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textGrey,
            ),
          ),
        ),
      ],
    );
  }
}
