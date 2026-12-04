import 'package:adoptive_ui/adoptive_ui.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const AdoptiveScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Adoptive UI Showcase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const StudentTrackingDetailView(),
    );
  }
}

class StudentTrackingDetailView extends StatefulWidget {
  const StudentTrackingDetailView({super.key});

  @override
  State<StudentTrackingDetailView> createState() =>
      _StudentTrackingDetailViewState();
}

class _StudentTrackingDetailViewState extends State<StudentTrackingDetailView> {
  int selectedStudentIndex = 0;
  int selectedTabIndex = 0;

  void _onSelectStudent(int index) {
    setState(() {
      selectedStudentIndex = index;
    });

    if (context.isPhone && !context.hasFold) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(
              title: Text('Student #${selectedStudentIndex + 101}'),
            ),
            body: SafeArea(
              child: StudentDetailPane(studentIndex: selectedStudentIndex),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdoptiveScaffold(
      wrapWithSafeArea: false,
      selectedIndex: selectedTabIndex,
      onDestinationSelected: (index) =>
          setState(() => selectedTabIndex = index),
      navigationDestinations: const [
        NavigationDestination(icon: Icon(Icons.people), label: 'Students'),
        NavigationDestination(icon: Icon(Icons.analytics), label: 'Summary'),
      ],
      appBar: AppBar(
        title: const Text('Student Tracking'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showAdoptivePaneDialog<void>(
                context: context,
                pane: AdoptiveTargetPane.auto,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Device Metrics'),
                  content: Text(
                    'Screen: ${context.screenType.name}\n'
                    'Posture: ${context.foldPosture.name}\n'
                    'Has Fold: ${context.hasFold}',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: AdoptiveTwoPane(
          primary: StudentListPane(
            selectedIndex: selectedStudentIndex,
            onSelect: _onSelectStudent,
          ),
          secondary: StudentDetailPane(studentIndex: selectedStudentIndex),
        ),
      ),
    );
  }
}

class StudentListPane extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const StudentListPane({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDualOrTablet = context.isTablet || context.hasFold;

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: 8,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final isSelected = isDualOrTablet && (index == selectedIndex);

        return Card(
          elevation: isSelected ? 3 : 1,
          color: isSelected
              ? Theme.of(context).colorScheme.primaryContainer
                    .withValues(alpha: 0.5)
              : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isSelected
                ? BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                    width: 1.5,
                  )
                : BorderSide.none,
          ),
          child: ListTile(
            onTap: () => onSelect(index),
            leading: CircleAvatar(
              radius: 20,
              backgroundColor: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.surfaceContainerHighest,
              foregroundColor: isSelected ? Colors.white : null,
              child: Text('${index + 1}'),
            ),
            title: Text(
              'Student #${index + 101}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
            subtitle: const Text('Grade 10 - Section A'),
            trailing: const Icon(Icons.chevron_right, size: 20),
          ),
        );
      },
    );
  }
}

class StudentDetailPane extends StatelessWidget {
  final int studentIndex;

  const StudentDetailPane({super.key, required this.studentIndex});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Student #${studentIndex + 101} Details',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Attendance',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: 0.85,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  const Text('92% Present this semester'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
