import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../models/attendance_record.dart';
import '../services/firebase_service.dart';
import '../widgets/export_report_widget.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({Key? key}) : super(key: key);

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  List<AttendanceRecord> _attendanceRecords = [];
  bool _isLoading = true;
  DateTime _selectedDate = DateTime.now();
  String _selectedFilter = 'All'; // All, Check In, Check Out

  @override
  void initState() {
    super.initState();
    _loadAttendanceRecords();
  }

  Future<void> _loadAttendanceRecords() async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<AttendanceRecord> records =
          await FirebaseService.getAttendanceRecords(_selectedDate);

      setState(() {
        _attendanceRecords = records;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading attendance records: $e');
      setState(() {
        _isLoading = false;
      });

      _showErrorSnackBar('Failed to load attendance records: $e');
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(
            context,
          ).copyWith(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue)),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _loadAttendanceRecords();
    }
  }

  List<AttendanceRecord> _getFilteredRecords() {
    if (_selectedFilter == 'All') {
      return _attendanceRecords;
    }

    AttendanceType filterType = _selectedFilter == 'Check In'
        ? AttendanceType.checkIn
        : AttendanceType.checkOut;

    return _attendanceRecords
        .where((record) => record.type == filterType)
        .toList();
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Export Attendance Data'),
          content: const SizedBox(
            width: double.maxFinite,
            child: ExportReportWidget(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showRecordDetails(AttendanceRecord record) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                record.type == AttendanceType.checkIn
                    ? Icons.login
                    : Icons.logout,
                color: record.type == AttendanceType.checkIn
                    ? Colors.green
                    : Colors.red,
              ),
              const SizedBox(width: 8),
              Text(
                record.type == AttendanceType.checkIn
                    ? 'Check In Details'
                    : 'Check Out Details',
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow('User', record.userName),
                _buildDetailRow(
                  'Time',
                  DateFormat('HH:mm:ss').format(record.timestamp),
                ),
                _buildDetailRow(
                  'Date',
                  DateFormat('EEEE, dd MMM yyyy').format(record.timestamp),
                ),
                if (record.confidence != null)
                  _buildDetailRow(
                    'Confidence',
                    '${(record.confidence! * 100).toStringAsFixed(1)}%',
                  ),
                const SizedBox(height: 16),

                if (record.photoPath != null &&
                    File(record.photoPath!).existsSync())
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Captured Photo:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 200,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(record.photoPath!),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ],
                  ),

                if (record.faceData != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      const Text(
                        'Face Detection Data:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      _buildFaceDataWidget(record.faceData!),
                    ],
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildFaceDataWidget(Map<String, dynamic> faceData) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (faceData['boundingBox'] != null)
            Text(
              'Face Size: ${faceData['boundingBox']['width'].toInt()} x ${faceData['boundingBox']['height'].toInt()}',
            ),

          if (faceData['headEulerAngleY'] != null)
            Text(
              'Head Rotation: ${faceData['headEulerAngleY'].toStringAsFixed(1)}°',
            ),

          if (faceData['smilingProbability'] != null)
            Text(
              'Smiling: ${(faceData['smilingProbability'] * 100).toStringAsFixed(1)}%',
            ),

          if (faceData['leftEyeOpenProbability'] != null)
            Text(
              'Left Eye Open: ${(faceData['leftEyeOpenProbability'] * 100).toStringAsFixed(1)}%',
            ),

          if (faceData['rightEyeOpenProbability'] != null)
            Text(
              'Right Eye Open: ${(faceData['rightEyeOpenProbability'] * 100).toStringAsFixed(1)}%',
            ),
        ],
      ),
    );
  }

  String _getAttendanceSummary() {
    List<AttendanceRecord> filteredRecords = _getFilteredRecords();
    int checkInCount = filteredRecords
        .where((r) => r.type == AttendanceType.checkIn)
        .length;
    int checkOutCount = filteredRecords
        .where((r) => r.type == AttendanceType.checkOut)
        .length;

    return 'Check In: $checkInCount, Check Out: $checkOutCount';
  }

  @override
  Widget build(BuildContext context) {
    List<AttendanceRecord> filteredRecords = _getFilteredRecords();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Attendance Recap',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Simplified Top Tabs
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildTab('Daily', true),
                  _buildTab('Payroll Schedule', false),
                  _buildTab('Monthly', false),
                ],
              ),
            ),

            // Main Content Area
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // Attendance Summary Card
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '70',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue[800],
                                    ),
                                  ),
                                  const Text('Total Employees'),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    _attendanceRecords.length.toString(),
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange[800],
                                    ),
                                  ),
                                  const Text('Working Days'),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          const Divider(),
                          const SizedBox(height: 16),
                          const Text(
                            'Attendance Recap',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          // List of employees (simulated from filtered records)
                          ...filteredRecords.map((record) {
                            return _buildEmployeeRow(
                                record.userName,
                                record.type == AttendanceType.checkIn ? 'General Labor' : 'N/A', // Simplified role
                                10); // Simplified days
                          }).toList(),
                          if (filteredRecords.isEmpty)
                            _buildEmptyState(),
                        ],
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

  Widget _buildTab(String title, bool isSelected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? Colors.blue[100] : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        title,
        style: TextStyle(
          color: isSelected ? Colors.blue[800] : Colors.grey[700],
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildEmployeeRow(String name, String role, int workingDays) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Colors.grey,
            child: Icon(Icons.person, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  role,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Total working days',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Text(
                '$workingDays days',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_busy, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No attendance records found',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'for ${DateFormat('dd MMM yyyy').format(_selectedDate)}',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadAttendanceRecords,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }
}