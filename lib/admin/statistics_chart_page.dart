import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class StatisticsChartPage extends StatefulWidget {
  const StatisticsChartPage({super.key});

  @override
  State<StatisticsChartPage> createState() => _StatisticsChartPageState();
}

class _StatisticsChartPageState extends State<StatisticsChartPage> {
  final dbRef = FirebaseDatabase.instance.ref();
  bool _isLoading = true;

  int _pendingRooms = 0;
  int _approvedRooms = 0;
  int _rejectedRooms = 0;
  
  int _adminCount = 0;
  int _regularUsers = 0;
  
  int _pendingReports = 0;
  int _resolvedReports = 0;
  int _dismissedReports = 0;

  // Dữ liệu theo ngày (7 ngày gần nhất)
  List<Map<String, dynamic>> _dailyRooms = [];
  List<Map<String, dynamic>> _dailyUsers = [];

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    setState(() => _isLoading = true);

    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      // Load rooms
      final roomsSnapshot = await dbRef.child('rooms').get();
      if (roomsSnapshot.exists && roomsSnapshot.value != null) {
        final rooms = roomsSnapshot.value as Map;
        _pendingRooms = 0;
        _approvedRooms = 0;
        _rejectedRooms = 0;

        final dailyRoomsMap = <String, int>{};
        for (var i = 6; i >= 0; i--) {
          final date = todayStart.subtract(Duration(days: i));
          final dateKey = DateFormat('dd/MM').format(date);
          dailyRoomsMap[dateKey] = 0;
        }

        for (var room in rooms.values) {
          if (room == null) continue;
          final status = room['status']?.toString() ?? '';
          if (status == 'pending') _pendingRooms++;
          if (status == 'approved') _approvedRooms++;
          if (status == 'rejected') _rejectedRooms++;

          final timestamp = room['timestamp'];
          if (timestamp != null) {
            final ts = (timestamp is int) ? timestamp : (timestamp is double) ? timestamp.toInt() : 0;
            if (ts > 0) {
              final date = DateTime.fromMillisecondsSinceEpoch(ts);
              final dateKey = DateFormat('dd/MM').format(date);
              if (dailyRoomsMap.containsKey(dateKey)) {
                dailyRoomsMap[dateKey] = (dailyRoomsMap[dateKey] ?? 0) + 1;
              }
            }
          }
        }

        _dailyRooms = dailyRoomsMap.entries.map((e) => {
          'date': e.key,
          'count': e.value,
        }).toList();
      }

      // Load users
      final usersSnapshot = await dbRef.child('users').get();
      if (usersSnapshot.exists && usersSnapshot.value != null) {
        final users = usersSnapshot.value as Map;
        _adminCount = 0;
        _regularUsers = 0;

        final dailyUsersMap = <String, int>{};
        for (var i = 6; i >= 0; i--) {
          final date = todayStart.subtract(Duration(days: i));
          final dateKey = DateFormat('dd/MM').format(date);
          dailyUsersMap[dateKey] = 0;
        }

        for (var userEntry in users.entries) {
          final userData = userEntry.value;
          if (userData == null || userData is! Map) continue;
          final role = userData['role']?.toString() ?? '';
          if (role == 'admin') {
            _adminCount++;
          } else {
            _regularUsers++;
          }

          final createdAt = userData['createdAt'];
          if (createdAt != null) {
            final ts = (createdAt is int) ? createdAt : (createdAt is double) ? createdAt.toInt() : 0;
            if (ts > 0) {
              final date = DateTime.fromMillisecondsSinceEpoch(ts);
              final dateKey = DateFormat('dd/MM').format(date);
              if (dailyUsersMap.containsKey(dateKey)) {
                dailyUsersMap[dateKey] = (dailyUsersMap[dateKey] ?? 0) + 1;
              }
            }
          }
        }

        _dailyUsers = dailyUsersMap.entries.map((e) => {
          'date': e.key,
          'count': e.value,
        }).toList();
      }

      // Load reports
      final reportsSnapshot = await dbRef.child('reports').get();
      if (reportsSnapshot.exists && reportsSnapshot.value != null) {
        final reports = reportsSnapshot.value as Map;
        _pendingReports = 0;
        _resolvedReports = 0;
        _dismissedReports = 0;

        for (var report in reports.values) {
          if (report == null) continue;
          final status = report['status']?.toString() ?? '';
          if (status == 'pending') _pendingReports++;
          if (status == 'resolved') _resolvedReports++;
          if (status == 'dismissed') _dismissedReports++;
        }
      }
    } catch (e) {
      print('❌ Lỗi load statistics: $e');
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Thống kê biểu đồ',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.indigo.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStatistics,
            tooltip: 'Làm mới',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStatistics,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Biểu đồ bài đăng theo ngày
                    _buildSectionTitle('Bài đăng theo ngày (7 ngày gần nhất)'),
                    const SizedBox(height: 16),
                    _buildLineChart(_dailyRooms, Colors.blue),
                    const SizedBox(height: 32),

                    // Biểu đồ người dùng theo ngày
                    _buildSectionTitle('Người dùng đăng ký theo ngày (7 ngày gần nhất)'),
                    const SizedBox(height: 16),
                    _buildLineChart(_dailyUsers, Colors.green),
                    const SizedBox(height: 32),

                    // Biểu đồ tròn - Trạng thái bài đăng
                    _buildSectionTitle('Trạng thái bài đăng'),
                    const SizedBox(height: 16),
                    _buildPieChart(
                      [
                        {'label': 'Đã duyệt', 'value': _approvedRooms.toDouble(), 'color': Colors.green},
                        {'label': 'Chờ duyệt', 'value': _pendingRooms.toDouble(), 'color': Colors.orange},
                        {'label': 'Bị từ chối', 'value': _rejectedRooms.toDouble(), 'color': Colors.red},
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Biểu đồ tròn - Phân loại người dùng
                    _buildSectionTitle('Phân loại người dùng'),
                    const SizedBox(height: 16),
                    _buildPieChart(
                      [
                        {'label': 'User thường', 'value': _regularUsers.toDouble(), 'color': Colors.blue},
                        {'label': 'Admin', 'value': _adminCount.toDouble(), 'color': Colors.purple},
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Biểu đồ tròn - Trạng thái báo cáo
                    _buildSectionTitle('Trạng thái báo cáo'),
                    const SizedBox(height: 16),
                    _buildPieChart(
                      [
                        {'label': 'Đã giải quyết', 'value': _resolvedReports.toDouble(), 'color': Colors.green},
                        {'label': 'Chờ xử lý', 'value': _pendingReports.toDouble(), 'color': Colors.orange},
                        {'label': 'Đã bỏ qua', 'value': _dismissedReports.toDouble(), 'color': Colors.grey},
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildLineChart(List<Map<String, dynamic>> data, Color color) {
    if (data.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'Chưa có dữ liệu',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    final maxValue = data.map((e) => e['count'] as int).reduce((a, b) => a > b ? a : b);
    final maxY = maxValue > 0 ? (maxValue * 1.2).ceil().toDouble() : 5.0;

    return Container(
      height: 250,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 5,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: Colors.grey[300]!,
                strokeWidth: 1,
              );
            },
          ),
          titlesData: FlTitlesData(
            show: true,
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value.toInt() >= 0 && value.toInt() < data.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        data[value.toInt()]['date'],
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey[600],
                        ),
                      ),
                    );
                  }
                  return const Text('');
                },
                reservedSize: 30,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return Text(
                    value.toInt().toString(),
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey[600],
                    ),
                  );
                },
                reservedSize: 40,
              ),
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border.all(color: Colors.grey[300]!),
          ),
          minX: 0,
          maxX: (data.length - 1).toDouble(),
          minY: 0,
          maxY: maxY,
          lineBarsData: [
            LineChartBarData(
              spots: data.asMap().entries.map((entry) {
                return FlSpot(entry.key.toDouble(), entry.value['count'].toDouble());
              }).toList(),
              isCurved: true,
              color: color,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: color.withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPieChart(List<Map<String, dynamic>> data) {
    final total = data.fold<double>(0, (sum, item) => sum + (item['value'] as num).toDouble());
    
    if (total == 0) {
      return Container(
        height: 250,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'Chưa có dữ liệu',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: data.map((item) {
                    final value = (item['value'] as num).toDouble();
                    final percentage = (value / total * 100).toStringAsFixed(1);
                    return PieChartSectionData(
                      value: value,
                      title: '$percentage%',
                      color: item['color'] as Color,
                      radius: 60,
                      titleStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: data.map((item) {
                final value = (item['value'] as num).toDouble();
                final percentage = (value / total * 100).toStringAsFixed(1);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: item['color'] as Color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['label'],
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${value.toInt()} ($percentage%)',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

