import 'package:flutter/material.dart';
import 'package:adoptive_ui/adoptive_ui.dart';

void main() {
  AdoptiveScaler.init(
    design: const Size(428, 926),
    defaultMinMargin: 16.0,
    defaultMinHorizontalPadding: 16.0,
    defaultMinVerticalPadding: 0.0,
    defaultCompactBreakpoint: 600.0,
    defaultExpandedBreakpoint: 840.0,
    defaultMaxContentWidth: 580.0,
  );
  runApp(const MyApp());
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

  void _onSelectStudent(int index) {
    setState(() {
      selectedStudentIndex = index;
    });

    if (context.isPhone && !context.hasFold) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AdoptiveAppBar(
              title: Text(
                'Student #${selectedStudentIndex + 101}',
                style: TextStyle(fontSize: 18.sp),
              ),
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
      appBar: AdoptiveAppBar(
        title: Text('Student Tracking', style: TextStyle(fontSize: 18.sp)),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Device: ${context.screenType.name} (Tablet: ${context.isTablet}, Fold: ${context.hasFold})',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: AdoptiveTwoPane(
          breakpoint: AdoptiveScaler.compactBreakpoint,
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
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      itemCount: 8,
      separatorBuilder: (_, _) => 10.verticalSpace,
      itemBuilder: (context, index) {
        final isSelected = isDualOrTablet && (index == selectedIndex);

        return Card(
          elevation: isSelected ? 3 : 1,
          color: isSelected
              ? Theme.of(context).colorScheme.primaryContainer
                    .withValues(alpha: 0.5)
              : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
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
              radius: 20.r,
              backgroundColor: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.surfaceContainerHighest,
              foregroundColor: isSelected ? Colors.white : null,
              child: Text('${index + 1}', style: TextStyle(fontSize: 14.sp)),
            ),
            title: Text(
              'Student #${index + 101}',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Grade 10 - Section A',
              style: TextStyle(fontSize: 12.sp),
            ),
            trailing: Icon(Icons.chevron_right, size: 20.r),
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
    return AdoptiveBox(
      maxContentWidth: 580,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28.r,
                    child: Icon(Icons.person, size: 28.r),
                  ),
                  16.horizontalSpace,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Student #${studentIndex + 101}',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        4.verticalSpace,
                        Text(
                          'Enrolled: Fall 2026',
                          style: TextStyle(fontSize: 13.sp),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            24.verticalSpace,
            Text(
              'Performance Summary',
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
            ),
            12.verticalSpace,
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.r),
                child: Column(
                  children: [
                    _MetricRow(label: 'Attendance Rate', value: '96.4%'),
                    Divider(height: 20.h),
                    _MetricRow(label: 'GPA', value: '3.85 / 4.0'),
                    Divider(height: 20.h),
                    _MetricRow(
                      label: 'Assignments Completed',
                      value: '42 / 44',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetricRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 14.sp)),
        Text(
          value,
          style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
