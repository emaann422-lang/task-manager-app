import 'dart:io';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:url_launcher/url_launcher.dart';
import '../models/task.dart';
import '../models/subtask.dart';
import '../models/repeat_settings.dart';
import '../repositories/task_repository.dart';

abstract class ExportService {
  Future<String> exportToCSV(List<Task> tasks);
  Future<String> exportToPDF(List<Task> tasks);
  Future<void> exportViaEmail(List<Task> tasks);
}

class ExportServiceImpl implements ExportService {
  final TaskRepository _taskRepository;
  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');
  final DateFormat _timeFormat = DateFormat('HH:mm');

  ExportServiceImpl(this._taskRepository);

  @override
  Future<String> exportToCSV(List<Task> tasks) async {
    // Prepare CSV data with headers
    List<List<dynamic>> rows = [
      [
        'ID',
        'Title',
        'Description',
        'Due Date',
        'Due Time',
        'Completed',
        'Repeat Type',
        'Repeat Days',
        'Created At',
        'Updated At',
        'Subtasks'
      ]
    ];

    // Add task data
    for (var task in tasks) {
      // Fetch subtasks for this task
      List<Subtask> subtasks = [];
      if (task.id != null) {
        subtasks = await _taskRepository.getSubtasksByTaskId(task.id!);
      }

      // Format subtasks as a string
      String subtasksStr = subtasks.isEmpty
          ? ''
          : subtasks
              .map((s) => '${s.isCompleted ? "[✓]" : "[ ]"} ${s.title}')
              .join('; ');

      rows.add([
        task.id ?? '',
        task.title,
        task.description ?? '',
        task.dueDate != null ? _dateFormat.format(task.dueDate!) : '',
        task.dueTime != null ? _timeFormat.format(task.dueTime!) : '',
        task.isCompleted ? 'Yes' : 'No',
        task.repeatSettings?.type.name ?? 'none',
        task.repeatSettings?.daysOfWeek?.join(',') ?? '',
        _dateFormat.format(task.createdAt),
        _dateFormat.format(task.updatedAt),
        subtasksStr,
      ]);
    }

    // Convert to CSV string
    String csv = const ListToCsvConverter().convert(rows);

    // Save to file
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final filePath = '${directory.path}/tasks_export_$timestamp.csv';
    final file = File(filePath);
    await file.writeAsString(csv);

    return filePath;
  }

  @override
  Future<String> exportToPDF(List<Task> tasks) async {
    final pdf = pw.Document();

    // Create PDF content
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Text(
                'Task Export',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
            ),
            pw.SizedBox(height: 20),
            ...tasks.map((task) => _buildTaskSection(task)),
          ];
        },
      ),
    );

    // Save to file
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final filePath = '${directory.path}/tasks_export_$timestamp.pdf';
    final file = File(filePath);
    await file.writeAsBytes(await pdf.save());

    return filePath;
  }

  pw.Widget _buildTaskSection(Task task) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 20),
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  task.title,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: task.isCompleted ? PdfColors.green100 : PdfColors.blue100,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Text(
                  task.isCompleted ? 'Completed' : 'Pending',
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: task.isCompleted ? PdfColors.green900 : PdfColors.blue900,
                  ),
                ),
              ),
            ],
          ),
          if (task.description != null && task.description!.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              task.description!,
              style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
            ),
          ],
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              if (task.dueDate != null) ...[
                pw.Text(
                  'Due: ${_dateFormat.format(task.dueDate!)}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                if (task.dueTime != null) ...[
                  pw.SizedBox(width: 4),
                  pw.Text(
                    'at ${_timeFormat.format(task.dueTime!)}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
                pw.SizedBox(width: 16),
              ],
              if (task.repeatSettings != null &&
                  task.repeatSettings!.type != RepeatType.none) ...[
                pw.Text(
                  'Repeat: ${task.repeatSettings!.type.name}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                if (task.repeatSettings!.daysOfWeek != null &&
                    task.repeatSettings!.daysOfWeek!.isNotEmpty) ...[
                  pw.SizedBox(width: 4),
                  pw.Text(
                    '(${_formatDaysOfWeek(task.repeatSettings!.daysOfWeek!)})',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ],
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Created: ${_dateFormat.format(task.createdAt)} | Updated: ${_dateFormat.format(task.updatedAt)}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  String _formatDaysOfWeek(List<int> days) {
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days.map((d) => dayNames[d - 1]).join(', ');
  }

  @override
  Future<void> exportViaEmail(List<Task> tasks) async {
    // Generate CSV content
    final csvPath = await exportToCSV(tasks);

    // Create email with attachment
    final Uri emailUri = Uri(
      scheme: 'mailto',
      query: _encodeQueryParameters({
        'subject': 'Task Export - ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
        'body': 'Please find attached the task export.\n\n'
            'Total tasks: ${tasks.length}\n'
            'Completed: ${tasks.where((t) => t.isCompleted).length}\n'
            'Pending: ${tasks.where((t) => !t.isCompleted).length}\n\n'
            'CSV file location: $csvPath',
      }),
    );

    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      throw Exception('Could not launch email client');
    }
  }

  String _encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }
}
