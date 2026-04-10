import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../services/database_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _todayFocusTime = 0;
  int _weeklyFocusTime = 0;
  int _tasksCompletedToday = 0;
  List<Map<String, dynamic>> _chartData = [];
  Map<DateTime, int> _calendarData = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    final today = await DatabaseService.instance.getTodayFocusTime();
    final weekly = await DatabaseService.instance.getWeeklyFocusTime();
    final completed = await DatabaseService.instance.getTasksCompletedToday();
    final data = await DatabaseService.instance.getWeeklyChartData();
    final calendarDataMap = await DatabaseService.instance.getMonthlyCalendarData();
    
    setState(() {
      _todayFocusTime = today;
      _weeklyFocusTime = weekly;
      _tasksCompletedToday = completed;
      _chartData = data;
      _calendarData = calendarDataMap;
      _isLoading = false;
    });
  }

  String _formatDuration(int seconds) {
    if (seconds < 3600) {
      return '${seconds ~/ 60}m';
    } else {
      final hours = seconds ~/ 3600;
      final mins = (seconds % 3600) ~/ 60;
      return '${hours}h ${mins}m';
    }
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color iconColor) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest ?? Theme.of(context).cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 32),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.displaySmall?.color),
            ),
            const SizedBox(height: 4),
            Text(
              title, 
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary)),
      );
    }

    // Process data to build the chart for the last 7 days
    final now = DateTime.now();
    final last7Days = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    
    final Map<String, int> dataMap = {};
    for (var row in _chartData) {
      final dateString = row['session_date'] as String;
      final totalSeconds = row['total_seconds'] as int? ?? 0;
      dataMap[dateString] = totalSeconds;
    }

    final barGroups = last7Days.asMap().entries.map((entry) {
      final idx = entry.key;
      final date = entry.value;
      final dateKey = DateFormat('yyyy-MM-dd').format(date);
      final valSeconds = dataMap[dateKey] ?? 0;
      final valMinutes = valSeconds / 60.0;

      return BarChartGroupData(
        x: idx,
        barRods: [
          BarChartRodData(
            toY: valMinutes,
            color: Theme.of(context).colorScheme.primary,
            width: 16,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        // Leading back button removed since this is a top-level tab now
      ),
      body: _isLoading 
        ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
        : SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
            // Summary Cards
            Row(
              children: [
                Expanded(child: _buildSummaryCard('Today Focus', _formatDuration(_todayFocusTime), Icons.today, Colors.blue)),
                const SizedBox(width: 8),
                Expanded(child: _buildSummaryCard('Weekly Focus', _formatDuration(_weeklyFocusTime), Icons.calendar_view_week, Colors.purple)),
                const SizedBox(width: 8),
                Expanded(child: _buildSummaryCard('Completed\nToday', '$_tasksCompletedToday', Icons.check_circle_outline, Colors.green)),
              ],
            ),
            
            const SizedBox(height: 48),
            
            Text(
              '7-Day Focus Trend (Minutes)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.titleLarge?.color),
            ),
            const SizedBox(height: 32),
            
            // Bar Chart
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: null,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          '${rod.toY.toInt()} min',
                          TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold),
                        );
                      }
                    )
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          final date = last7Days[value.toInt()];
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              DateFormat('E').format(date),
                              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12),
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: barGroups,
                ),
              ),
            ),
            
            const SizedBox(height: 48),

            Text(
              'Focus Streak Heatmap',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.titleLarge?.color),
            ),
            const SizedBox(height: 16),
            
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerHighest ?? Theme.of(context).cardColor,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: TableCalendar(
                  firstDay: DateTime.utc(2024, 1, 1),
                  lastDay: DateTime.now().add(const Duration(days: 365)),
                  focusedDay: DateTime.now(),
                  availableCalendarFormats: const {
                    CalendarFormat.month: 'Month',
                  },
                  headerStyle: HeaderStyle(
                    titleCentered: true,
                    formatButtonVisible: false,
                    titleTextStyle: TextStyle(
                      color: Theme.of(context).textTheme.titleLarge?.color,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    leftChevronIcon: Icon(Icons.chevron_left, color: Theme.of(context).iconTheme.color),
                    rightChevronIcon: Icon(Icons.chevron_right, color: Theme.of(context).iconTheme.color),
                  ),
                  daysOfWeekStyle: DaysOfWeekStyle(
                    weekdayStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                    weekendStyle: TextStyle(color: Theme.of(context).colorScheme.primary),
                  ),
                  calendarStyle: CalendarStyle(
                    defaultTextStyle: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                    weekendTextStyle: TextStyle(color: Theme.of(context).colorScheme.primary),
                    outsideTextStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5)),
                    todayDecoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondary.withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    todayTextStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  calendarBuilders: CalendarBuilders(
                    defaultBuilder: (context, day, focusedDay) {
                      final normalizeDay = DateTime.utc(day.year, day.month, day.day);
                      if (_calendarData.containsKey(normalizeDay) && _calendarData[normalizeDay]! > 0) {
                        return Container(
                          margin: const EdgeInsets.all(6.0),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.6),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${day.day}',
                            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontWeight: FontWeight.bold),
                          ),
                        );
                      }
                      return null; // Return null to use default styling
                    },
                    todayBuilder: (context, day, focusedDay) {
                      final normalizeDay = DateTime.utc(day.year, day.month, day.day);
                      if (_calendarData.containsKey(normalizeDay) && _calendarData[normalizeDay]! > 0) {
                        // Priority styling for today if it matches a streak
                        return Container(
                          margin: const EdgeInsets.all(6.0),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary, // solid primary
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${day.day}',
                            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontWeight: FontWeight.bold),
                          ),
                        );
                      }
                      return null; 
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
      ),
    );
  }
}
